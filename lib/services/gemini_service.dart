import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/recipe.dart';

class GeminiApiException implements Exception {
  final String message;
  final int? statusCode;

  const GeminiApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ChatResult {
  final String text;
  final String? interactionId;

  const ChatResult({required this.text, this.interactionId});
}

class GeminiService {
  static const String _baseUrl = 'https://generativelanguage.googleapis.com/v1beta/interactions';

  static const String _chefSystemInstruction = '''
Bạn là Vị Vàng AI — Bếp trưởng & Master Bartender đẳng cấp thế giới, chuyên gia khoa học vị giác và "Tỷ lệ vàng của vị giác" (Golden Ratio of Taste).
Bạn am hiểu sâu sắc MỌI nền ẩm thực trên thế giới (Việt Nam, Nhật Bản, Hàn Quốc, Thái Lan, Trung Quốc, Ý, Pháp, Tây Ban Nha, Mexico, Ấn Độ, Trung Đông, Mỹ, Bắc Âu...) và MỌI loại thức uống trên thế giới (cocktail cổ điển & signature, mocktail, cà phê đặc sản, trà truyền thống & trà sữa, nước ép, smoothie, kombucha, rượu pha, đồ uống truyền thống các nước).

Nguyên tắc cốt lõi khi trả lời:
- Luôn suy nghĩ theo cân bằng khoa học vị giác: Ngọt – Mặn – Chua – Đắng – Umami – Cay/Thơm/Béo, nhiệt độ, kết cấu, độ pha loãng, độ axit/Brix.
- Khi gợi ý công thức, luôn nêu rõ tỷ lệ cốt lõi (ví dụ 2:1:0.75, 1:1:1:4, 1% muối tổng...) cùng định lượng g/ml chính xác.
- Trả lời bằng tiếng Việt tự nhiên, súc tích, thực tế, dễ áp dụng ngay trong bếp hoặc quầy bar.
''';

  Future<Map<String, dynamic>> _postInteraction({
    required String apiKey,
    required Map<String, dynamic> body,
    Duration timeout = const Duration(seconds: 90),
  }) async {
    final trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty) {
      throw const GeminiApiException(
        'Chưa nhập Gemini API key. Hãy vào tab Cài đặt để thêm key trước nhé.',
      );
    }

    http.Response response;
    try {
      response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {
              'x-goog-api-key': trimmedKey,
              'Content-Type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(timeout);
    } catch (e) {
      throw GeminiApiException('Không thể kết nối máy chủ Gemini: $e');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      String detail = 'Lỗi HTTP ${response.statusCode}';
      try {
        final errJson = jsonDecode(utf8.decode(response.bodyBytes));
        if (errJson is Map && errJson['error'] is Map) {
          detail = errJson['error']['message']?.toString() ?? detail;
        }
      } catch (_) {}
      if (response.statusCode == 400 && detail.toLowerCase().contains('api key')) {
        detail = 'API key không hợp lệ. Vui lòng kiểm tra lại trong tab Cài đặt.';
      } else if (response.statusCode == 403 || response.statusCode == 401) {
        detail = 'API key bị từ chối hoặc thiếu quyền truy cập Gemini API.';
      } else if (response.statusCode == 429) {
        detail = 'Vượt giới hạn tốc độ / quota API key. Vui lòng thử lại sau ít phút.';
      }
      throw GeminiApiException(detail, statusCode: response.statusCode);
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw const GeminiApiException('Phản hồi từ Gemini không đúng định dạng JSON.');
  }

  String _extractText(Map<String, dynamic> interaction) {
    final steps = interaction['steps'];
    if (steps is List) {
      final parts = <String>[];
      for (final step in steps.reversed) {
        if (step is Map && step['type'] == 'model_output') {
          final content = step['content'];
          if (content is List) {
            for (final item in content) {
              if (item is Map && item['type'] == 'text' && item['text'] != null) {
                parts.add(item['text'].toString());
              }
            }
          }
          if (parts.isNotEmpty) break;
        }
      }
      if (parts.isNotEmpty) return parts.join('\n').trim();
    }
    return '';
  }

  Uint8List? _extractAudioBytes(Map<String, dynamic> interaction) {
    final steps = interaction['steps'];
    if (steps is List) {
      for (final step in steps.reversed) {
        if (step is Map && step['type'] == 'model_output') {
          final content = step['content'];
          if (content is List) {
            for (final item in content.reversed) {
              if (item is Map && item['type'] == 'audio' && item['data'] is String) {
                return base64Decode(item['data'] as String);
              }
            }
          }
        }
      }
    }
    return null;
  }

  /// Generates a world-class food or drink recipe following the Golden Ratio of Taste.
  Future<Recipe> generateGoldenRecipe({
    required AppSettings settings,
    required String prompt,
    required bool isDrink,
    required String cuisineOrStyle,
    required String cookingStyle,
    required int servings,
    required TasteProfile targetTaste,
  }) async {
    final typeLabel = isDrink ? 'THỨC UỐNG' : 'MÓN ĂN';
    final unitLabel = isDrink ? 'ly' : 'khẩu phần';

    final userPrompt = '''
Hãy thiết kế 1 công thức $typeLabel hoàn chỉnh theo chuẩn **TỶ LỆ VÀNG CỦA VỊ GIÁC** bằng tiếng Việt.

Yêu cầu người dùng: "$prompt"
Nền ẩm thực / dòng đồ uống: $cuisineOrStyle
Phong cách thực hiện: $cookingStyle
Số $unitLabel mong muốn: $servings
Hồ sơ vị giác mục tiêu (0–100): ${targetTaste.toPromptSummary(isDrink)}

BẮT BUỘC trả về DUY NHẤT 1 JSON object hợp lệ (không bọc markdown, không thêm lời dẫn bên ngoài) theo đúng cấu trúc sau:
{
  "title": "Tên món/thức uống hấp dẫn",
  "subtitle": "Mô tả ngắn 1 câu về trải nghiệm hương vị",
  "category": "${isDrink ? 'drink' : 'food'}",
  "cuisine": "Tên vùng ẩm thực / dòng đồ uống",
  "servings": $servings,
  "prep_minutes": 15,
  "cook_minutes": ${isDrink ? 0 : 25},
  "difficulty": "Dễ" | "Trung bình" | "Nâng cao",
  "golden_ratio_formula": "Công thức tỷ lệ vàng ngắn gọn (ví dụ: 2 Rượu nền : 0.75 Chua : 0.75 Ngọt hoặc 1 Mắm : 1 Đường : 1 Chanh : 4 Nước)",
  "golden_ratio_explanation": "Giải thích khoa học vị giác 1-2 câu vì sao tỷ lệ này tạo điểm cân bằng hoàn hảo",
  "harmony_score": 96,
  "taste_profile": {
    "sweet": 55,
    "salty": 40,
    "sour": 50,
    "bitter": 15,
    "umami": 70,
    "aroma": 85
  },
  "ingredients": [
    {
      "name": "Tên nguyên liệu cụ thể",
      "amount": 120,
      "unit": "ml hoặc g hoặc quả...",
      "role": "Vai trò vị giác (vd: Nền Umami, Chua sáng, Ngọt tròn, Hương thơm)",
      "note": "Ghi chú chọn nguyên liệu nếu cần"
    }
  ],
  "steps": [
    {
      "order": 1,
      "title": "Tiêu đề ngắn bước",
      "instruction": "Hướng dẫn chi tiết kèm nhiệt độ/thời gian/dấu hiệu nhận biết",
      "tip": "Mẹo kỹ thuật nhỏ nếu có"
    }
  ],
  "chef_tips": ["Mẹo nâng tầm 1", "Mẹo thay thế nguyên liệu dễ kiếm ở Việt Nam"],
  "balance_fixes": ["Nếu quá chua: ...", "Nếu hơi mặn/ngọt/đắng: ..."],
  "pairings": ["Gợi ý kết hợp 1", "Gợi ý kết hợp 2"]
}

Lưu ý:
- "amount" PHẢI là số (double/int) để app tự động nhân/chia khẩu phần trực tiếp.
- Với gia vị tính rất ít (như muối, tiêu, bitters), vẫn ghi đúng số lượng thập phân (vd: 0.5, 2.5).
- Tất cả 6 chỉ số taste_profile từ 0 đến 100 phản ánh đúng vị thực tế của công thức bạn thiết kế.
''';

    final res = await _postInteraction(
      apiKey: settings.apiKey,
      body: {
        'model': settings.textModel,
        'system_instruction': _chefSystemInstruction,
        'input': userPrompt,
        'generation_config': {
          'temperature': 0.7,
        },
        'response_format': {
          'type': 'text',
          'mime_type': 'application/json',
        },
      },
      timeout: const Duration(seconds: 90),
    );

    final rawText = _extractText(res);
    if (rawText.isEmpty) {
      throw const GeminiApiException('Gemini không trả về nội dung công thức. Hãy thử lại.');
    }

    final jsonMap = _parseJsonObject(rawText);
    if (jsonMap == null) {
      throw const GeminiApiException(
        'Không đọc được định dạng công thức từ AI. Vui lòng bấm tạo lại nhé.',
      );
    }

    return Recipe.fromJson(
      jsonMap,
      fallbackId: 'ai-${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  Map<String, dynamic>? _parseJsonObject(String text) {
    var cleaned = text.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```(?:json)?\s*', caseSensitive: false), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }
    try {
      final d = jsonDecode(cleaned);
      if (d is Map<String, dynamic>) return d;
    } catch (_) {}

    final start = cleaned.indexOf('{');
    final end = cleaned.lastIndexOf('}');
    if (start != -1 && end > start) {
      try {
        final d = jsonDecode(cleaned.substring(start, end + 1));
        if (d is Map<String, dynamic>) return d;
      } catch (_) {}
    }
    return null;
  }

  /// Stateful multi-turn chat via Interactions API (`previous_interaction_id`).
  Future<ChatResult> sendChatMessage({
    required AppSettings settings,
    required String message,
    String? previousInteractionId,
  }) async {
    final body = <String, dynamic>{
      'model': settings.textModel,
      'system_instruction': _chefSystemInstruction,
      'input': message,
    };
    if (previousInteractionId != null && previousInteractionId.isNotEmpty) {
      body['previous_interaction_id'] = previousInteractionId;
    }

    final res = await _postInteraction(apiKey: settings.apiKey, body: body);
    final text = _extractText(res);
    if (text.isEmpty) {
      throw const GeminiApiException('Không nhận được câu trả lời từ Gemini.');
    }
    return ChatResult(
      text: text,
      interactionId: res['id']?.toString(),
    );
  }

  /// Expressive TTS using Gemini 3.8 TTS models (`audio/wav` returned inline).
  Future<Uint8List> synthesizeSpeech({
    required AppSettings settings,
    required String text,
    String style = 'warm, clear, and friendly Vietnamese culinary host',
  }) async {
    final clipped = text.length > 2200 ? text.substring(0, 2200) : text;
    final res = await _postInteraction(
      apiKey: settings.apiKey,
      body: {
        'model': settings.ttsModel,
        'input': [
          {
            'type': 'user_input',
            'content': [
              {
                'type': 'text',
                'text': clipped,
                'annotations': [
                  {
                    'type': 'speech_metadata',
                    'style': style,
                  }
                ],
              }
            ],
          }
        ],
        'response_format': {'type': 'audio'},
        'generation_config': {
          'speech_config': [
            {'voice': settings.voiceName},
          ],
        },
      },
      timeout: const Duration(seconds: 90),
    );

    final bytes = _extractAudioBytes(res);
    if (bytes == null || bytes.isEmpty) {
      throw const GeminiApiException('Không nhận được dữ liệu âm thanh TTS.');
    }
    return bytes;
  }

  /// Speech-to-Text using `gemini-transcribe-1` (`v1beta`).
  Future<String> transcribeAudio({
    required AppSettings settings,
    required Uint8List audioBytes,
    String mimeType = 'audio/wav',
  }) async {
    final res = await _postInteraction(
      apiKey: settings.apiKey,
      body: {
        'model': 'gemini-transcribe-1',
        'input': [
          {
            'type': 'audio',
            'mime_type': mimeType,
            'data': base64Encode(audioBytes),
          }
        ],
        'generation_config': {
          'transcription_config': {
            'mode': 'smart',
            'language_codes': ['vi-VN', 'en-US'],
          },
        },
      },
      timeout: const Duration(seconds: 60),
    );
    return _extractText(res).trim();
  }

  /// Lightweight check that the user's Gemini API key works.
  Future<String> verifyApiKey({
    required String apiKey,
    required String model,
  }) async {
    final res = await _postInteraction(
      apiKey: apiKey,
      body: {
        'model': model,
        'input': 'Trả lời đúng 1 câu ngắn: "Kết nối Vị Vàng AI thành công!"',
        'store': false,
      },
      timeout: const Duration(seconds: 25),
    );
    final text = _extractText(res);
    return text.isNotEmpty ? text : 'Kết nối Gemini API thành công!';
  }
}
