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
  static const String _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/interactions';

  static const String _chefSystemInstruction = '''
Bạn là Vị Vàng AI — Bếp trưởng, Master Bartender & Nghệ nhân ngâm ủ rượu Đông - Tây đẳng cấp thế giới, chuyên gia khoa học vị giác và "Tỷ lệ vàng của vị giác" (Golden Ratio of Taste).
Bạn am hiểu sâu sắc:
- MỌI nền ẩm thực trên thế giới (Việt Nam, Trung Hoa, Nhật Bản, Hàn Quốc, Thái Lan, Ý, Pháp, Tây Ban Nha, Mexico, Ấn Độ, Trung Đông, Mỹ, Bắc Âu...).
- MỌI loại thức uống trên thế giới (cocktail cổ điển & signature, mocktail, cà phê đặc sản, trà truyền thống & trà sữa, nước ép, smoothie, kombucha, đồ uống lên men...).
- MỌI kỹ thuật NGÂM RƯỢU ĐÔNG - TÂY (rượu hoa quả, rượu thảo mộc phương Đông, rượu thuốc truyền thống, rượu mùi/liqueur phương Tây như Limoncello/Amaretto/Kahlúa, Gin/Vodka infusion, Spiced Rum, Mulled Wine, ủ gỗ sồi).

Nguyên tắc cốt lõi:
- Luôn suy nghĩ theo cân bằng khoa học vị giác: Ngọt – Mặn – Chua – Đắng – Umami – Cay/Thơm/Béo/Nồng độ, nhiệt độ, kết cấu, độ pha loãng, độ axit/Brix.
- Khi gợi ý công thức, KHÔNG BAO GIỜ bỏ sót các gia vị nhỏ như muối, đường, tiêu, bột ngọt (mì chính), hạt nêm, nước mắm, xì dầu, dầu hào, giấm, rượu nấu, dầu mè, gừng, tỏi, thảo mộc, bitters, đá viên...
- Luôn ghi SONG SONG cả đơn vị chuẩn (g/ml/kg/lít) VÀ đơn vị gia đình Việt Nam (muỗng cà phê, muỗng canh, chén, cốc, ly, nhúm...).
- Quy trình phải siêu chi tiết, rõ ràng, kèm mức lửa/nhiệt độ, thời gian, dấu hiệu nhận biết đạt chuẩn và lỗi người mới hay gặp để NGƯỜI MỚI CŨNG LÀM THÀNH CÔNG NGAY LẦN ĐẦU.
- Trả lời bằng tiếng Việt tự nhiên, súc tích, thực tế, dễ áp dụng ngay trong bếp hoặc quầy bar.
''';

  Future<Map<String, dynamic>> _postInteraction({
    required String apiKey,
    required Map<String, dynamic> body,
    Duration timeout = const Duration(seconds: 100),
  }) async {
    final trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty) {
      throw const GeminiApiException(
        'Chưa nhập Gemini API key. Hãy vào tab Sổ tay để thêm key trước nhé.',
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
      if (response.statusCode == 400 &&
          detail.toLowerCase().contains('api key')) {
        detail =
            'API key không hợp lệ. Vui lòng kiểm tra lại trong tab Sổ tay.';
      } else if (response.statusCode == 403 || response.statusCode == 401) {
        detail = 'API key bị từ chối hoặc thiếu quyền truy cập Gemini API.';
      } else if (response.statusCode == 429) {
        detail =
            'Vượt giới hạn tốc độ / quota API key. Vui lòng thử lại sau ít phút.';
      }
      throw GeminiApiException(detail, statusCode: response.statusCode);
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw const GeminiApiException(
        'Phản hồi từ Gemini không đúng định dạng JSON.');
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
              if (item is Map &&
                  item['type'] == 'text' &&
                  item['text'] != null) {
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
              if (item is Map &&
                  item['type'] == 'audio' &&
                  item['data'] is String) {
                return base64Decode(item['data'] as String);
              }
            }
          }
        }
      }
    }
    return null;
  }

  /// Generates a world-class food, drink, or East-West infusion recipe following the Golden Ratio of Taste.
  /// Optionally analyzes an attached photo of a dish/drink or raw ingredients.
  Future<Recipe> generateGoldenRecipe({
    required AppSettings settings,
    required String prompt,
    required String category, // 'food' | 'drink' | 'infusion'
    required String cuisineOrStyle,
    required String cookingStyle,
    required int servings,
    required TasteProfile targetTaste,
    Uint8List? imageBytes,
    String imageMimeType = 'image/jpeg',
    String imageAnalysisMode = 'dish', // 'dish' | 'ingredients'
  }) async {
    final isDrink = category == 'drink';
    final isInfusion = category == 'infusion';
    final typeLabel = isInfusion
        ? 'RƯỢU NGÂM ĐÔNG - TÂY (INFUSION / LIQUEUR)'
        : (isDrink ? 'THỨC UỐNG' : 'MÓN ĂN');
    final unitLabel = isInfusion ? 'lít thành phẩm' : (isDrink ? 'ly' : 'khẩu phần');

    final imageDirective = imageBytes == null
        ? ''
        : (imageAnalysisMode == 'ingredients'
            ? '\nNHIỆM VỤ PHÂN TÍCH ẢNH (NGUYÊN LIỆU CÓ SẴN): Hãy quan sát kỹ tất cả nguyên liệu trong ảnh, kết hợp chúng với gia vị cơ bản trong bếp để sáng tạo ra công thức $typeLabel ngon nhất theo chuẩn tỷ lệ vàng. Nêu rõ tên các nguyên liệu đã nhận diện trong subtitle.\n'
            : '\nNHIỆM VỤ PHÂN TÍCH ẢNH (MÓN/ĐỒ UỐNG TRONG ẢNH): Hãy nhận diện chính xác món ăn / thức uống / rượu ngâm trong ảnh (màu sắc, topping, kết cấu, sốt, loại ly), suy luận công thức tái tạo chuẩn vị và nâng tầm theo tỷ lệ vàng vị giác.\n');

    final infusionSchemaHint = isInfusion
        ? '''
  "infusion_guide": {
    "base_spirit": "Loại rượu nền & độ cồn khuyến nghị (vd: Rượu gạo nếp 35-38° hoặc Vodka 40-50°)",
    "infusion_ratio": "Tỷ lệ ngâm chuẩn (vd: 1 kg nguyên liệu : 0.7 kg đường phèn : 1.5 lít rượu)",
    "aging_duration": "Thời gian ủ & tần suất lắc đảo",
    "storage_temp": "Nhiệt độ & ánh sáng bảo quản",
    "vessel_prep": "Cách chọn & tiệt trùng bình thủy tinh, sơ chế khô ráo",
    "filtering_step": "Khi nào lọc bã và cách chiết chai bảo quản",
    "safety_note": "Lưu ý an toàn thực phẩm, độc tố cần tránh & liều dùng hợp lý"
  },'''
        : '';

    final userPrompt = '''
Hãy thiết kế 1 công thức $typeLabel hoàn chỉnh, SIÊU CHI TIẾT theo chuẩn **TỶ LỆ VÀNG CỦA VỊ GIÁC** bằng tiếng Việt để ngay cả người mới nấu/pha chế lần đầu cũng thành công.
$imageDirective
Yêu cầu người dùng: "${prompt.isEmpty ? 'Phân tích hình ảnh đính kèm và tạo công thức chuẩn tỷ lệ vàng.' : prompt}"
Nền ẩm thực / phong cách: $cuisineOrStyle
Chế độ thực hiện: $cookingStyle
Số $unitLabel mong muốn: $servings
Hồ sơ vị giác mục tiêu (0–100): ${targetTaste.toPromptSummary(category)}

BẮT BUỘC trả về DUY NHẤT 1 JSON object hợp lệ (không bọc markdown, không thêm lời dẫn bên ngoài):
{
  "title": "Tên món / thức uống / rượu ngâm hấp dẫn",
  "subtitle": "Mô tả ngắn 1 câu về trải nghiệm hương vị (nếu từ ảnh, ghi nhận diện từ ảnh)",
  "category": "$category",
  "cuisine": "$cuisineOrStyle",
  "servings": $servings,
  "prep_minutes": 15,
  "cook_minutes": ${isDrink || isInfusion ? 0 : 25},
  "difficulty": "Dễ" | "Trung bình" | "Nâng cao",
  "golden_ratio_formula": "Tỷ lệ vàng ngắn gọn (vd: 2 Xì dầu : 2 Giấm đen : 1.5 Đường : 1 Rượu hoặc 1 kg Mơ : 0.7 kg Đường phèn : 1.5 L Rượu)",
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
  "equipment": ["Dụng cụ cần có 1", "Dụng cụ 2"],
  "prep_checklist": ["Bước sơ chế trước khi bật bếp / pha chế 1", "Bước 2"],
  "ingredients": [
    {
      "name": "Tên nguyên liệu / gia vị cụ thể",
      "amount": 120,
      "unit": "g hoặc ml hoặc kg hoặc lít hoặc giọt...",
      "household_measure": "Quy đổi gia đình (vd: 1 muỗng cà phê, 2 muỗng canh, ½ chén, 1 cốc, 1 ly, 1 nhúm)",
      "role": "Vai trò vị giác (vd: Nền Umami, Mặn cân vị, Cay thơm, Chua sáng)",
      "note": "Mẹo chọn hoặc thay thế ngắn"
    }
  ],
  "steps": [
    {
      "order": 1,
      "title": "Tiêu đề ngắn gọn hành động chính",
      "instruction": "Hướng dẫn siêu chi tiết từng thao tác cụ thể, KHÔNG nói mơ hồ kiểu 'nêm vừa ăn'",
      "time_label": "3–4 phút",
      "temperature_or_heat": "Lửa vừa nhỏ (~140°C) hoặc Lạnh 4°C",
      "visual_cue": "Dấu hiệu nhận biết đạt chuẩn (màu sắc, mùi thơm, tiếng xèo, độ sệt, bọt khí...)",
      "common_mistake": "Lỗi người mới hay gặp và cách tránh",
      "tip": "Mẹo đầu bếp/bartender giúp ngon hơn",
      "duration_seconds": 180
    }
  ],
  "quality_check": "Cách nếm/kiểm tra cuối cùng trước khi bày ra đĩa/ly/chiết chai",
$infusionSchemaHint
  "chef_tips": ["Mẹo nâng tầm 1", "Cách thay thế nguyên liệu dễ mua ở Việt Nam"],
  "balance_fixes": ["Nếu hơi chua: ...", "Nếu hơi mặn/ngọt/đắng/cay/gắt cồn: ..."],
  "pairings": ["Gợi ý kết hợp 1", "Gợi ý kết hợp 2"]
}

RÀNG BUỘC QUAN TRỌNG:
1. "ingredients" PHẢI liệt kê ĐẦY ĐỦ TẤT CẢ gia vị nhỏ nhất (muối, đường, tiêu, bột ngọt/mì chính, hạt nêm, nước mắm, xì dầu, dầu hào, giấm, rượu nấu, dầu ăn, dầu mè, tỏi, gừng, hành, bitters, đá viên, nước lọc...). KHÔNG ĐƯỢC gộp chung "gia vị vừa đủ".
2. "amount" PHẢI là số (double/int) chính xác để app tự nhân/chia khẩu phần trực tiếp.
3. "household_measure" PHẢI luôn điền rõ bằng muỗng cà phê / muỗng canh / chén / cốc / ly / nhúm... tương ứng với đúng số "servings" ban đầu.
4. "steps" phải đủ từ 4 đến 7 bước chi tiết (sơ chế → pha sốt/nền → chế biến chính → hoàn thiện) kèm "visual_cue" và "common_mistake" thực tế.
5. Nếu "category" là "infusion", BẮT BUỘC điền đầy đủ "infusion_guide".
''';

    final dynamic inputPayload = imageBytes == null
        ? userPrompt
        : [
            {'type': 'text', 'text': userPrompt},
            {
              'type': 'image',
              'mime_type': imageMimeType,
              'data': base64Encode(imageBytes),
            },
          ];

    final res = await _postInteraction(
      apiKey: settings.apiKey,
      body: {
        'model': settings.textModel,
        'system_instruction': _chefSystemInstruction,
        'input': inputPayload,
        'generation_config': {
          'temperature': 0.65,
        },
        'response_format': {
          'type': 'text',
          'mime_type': 'application/json',
        },
      },
      timeout: const Duration(seconds: 100),
    );

    final rawText = _extractText(res);
    if (rawText.isEmpty) {
      throw const GeminiApiException(
          'Gemini không trả về nội dung công thức. Hãy thử lại.');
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

  /// Stateful multi-turn chat via Interactions API (`previous_interaction_id`), with optional image.
  Future<ChatResult> sendChatMessage({
    required AppSettings settings,
    required String message,
    String? previousInteractionId,
    Uint8List? imageBytes,
    String imageMimeType = 'image/jpeg',
  }) async {
    final dynamic inputPayload = imageBytes == null
        ? message
        : [
            {'type': 'text', 'text': message},
            {
              'type': 'image',
              'mime_type': imageMimeType,
              'data': base64Encode(imageBytes),
            },
          ];

    final body = <String, dynamic>{
      'model': settings.textModel,
      'system_instruction': _chefSystemInstruction,
      'input': inputPayload,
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
