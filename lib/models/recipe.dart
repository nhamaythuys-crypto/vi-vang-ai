import 'dart:convert';

class TasteProfile {
  final double sweet; // 0..100
  final double salty; // 0..100
  final double sour; // 0..100
  final double bitter; // 0..100
  final double umami; // 0..100
  final double aroma; // 0..100 (Cay / Thơm / Béo tùy món)

  const TasteProfile({
    required this.sweet,
    required this.salty,
    required this.sour,
    required this.bitter,
    required this.umami,
    required this.aroma,
  });

  static const TasteProfile balancedFood = TasteProfile(
    sweet: 45,
    salty: 60,
    sour: 40,
    bitter: 15,
    umami: 75,
    aroma: 65,
  );

  static const TasteProfile balancedDrink = TasteProfile(
    sweet: 55,
    salty: 10,
    sour: 55,
    bitter: 30,
    umami: 10,
    aroma: 80,
  );

  TasteProfile copyWith({
    double? sweet,
    double? salty,
    double? sour,
    double? bitter,
    double? umami,
    double? aroma,
  }) {
    return TasteProfile(
      sweet: sweet ?? this.sweet,
      salty: salty ?? this.salty,
      sour: sour ?? this.sour,
      bitter: bitter ?? this.bitter,
      umami: umami ?? this.umami,
      aroma: aroma ?? this.aroma,
    );
  }

  Map<String, dynamic> toJson() => {
        'sweet': sweet,
        'salty': salty,
        'sour': sour,
        'bitter': bitter,
        'umami': umami,
        'aroma': aroma,
      };

  factory TasteProfile.fromJson(Map<String, dynamic> json) {
    double clampNum(dynamic v, double fallback) {
      if (v is num) return v.toDouble().clamp(0, 100);
      if (v is String) {
        final parsed = double.tryParse(v);
        if (parsed != null) return parsed.clamp(0, 100);
      }
      return fallback;
    }

    return TasteProfile(
      sweet: clampNum(json['sweet'], 50),
      salty: clampNum(json['salty'], 40),
      sour: clampNum(json['sour'], 40),
      bitter: clampNum(json['bitter'], 20),
      umami: clampNum(json['umami'], 50),
      aroma: clampNum(json['aroma'] ?? json['spicy_aroma'], 65),
    );
  }

  String toPromptSummary(bool isDrink) {
    return isDrink
        ? 'Ngọt ${sweet.round()}/100, Chua ${sour.round()}/100, Đắng ${bitter.round()}/100, Mặn cân vị ${salty.round()}/100, Hậu vị sâu ${umami.round()}/100, Hương thơm/Nồng độ ${aroma.round()}/100'
        : 'Ngọt ${sweet.round()}/100, Mặn ${salty.round()}/100, Chua ${sour.round()}/100, Đắng ${bitter.round()}/100, Umami ${umami.round()}/100, Cay/Thơm/Béo ${aroma.round()}/100';
  }
}

class RecipeIngredient {
  final String name;
  final double amount;
  final String unit;
  final String role; // Vai trò vị giác (vd: Tạo ngọt, Nền Umami, Cân chua)
  final String? note;

  const RecipeIngredient({
    required this.name,
    required this.amount,
    required this.unit,
    this.role = '',
    this.note,
  });

  String formatAmount(double scale) {
    final val = amount * scale;
    if (val <= 0) return unit;
    if (val >= 100) return '${val.round()} $unit'.trim();
    if ((val - val.roundToDouble()).abs() < 0.05) {
      return '${val.round()} $unit'.trim();
    }
    final formatted = val < 10 ? val.toStringAsFixed(1) : val.toStringAsFixed(0);
    return '${formatted.replaceAll(RegExp(r'\.0$'), '')} $unit'.trim();
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'amount': amount,
        'unit': unit,
        'role': role,
        if (note != null && note!.isNotEmpty) 'note': note,
      };

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) {
    double amt = 0;
    final rawAmt = json['amount'];
    if (rawAmt is num) {
      amt = rawAmt.toDouble();
    } else if (rawAmt is String) {
      amt = double.tryParse(rawAmt.replaceAll(',', '.')) ?? 0;
    }
    return RecipeIngredient(
      name: (json['name'] ?? '').toString(),
      amount: amt,
      unit: (json['unit'] ?? '').toString(),
      role: (json['role'] ?? '').toString(),
      note: json['note']?.toString(),
    );
  }
}

class RecipeStepItem {
  final int order;
  final String title;
  final String instruction;
  final String? tip;

  const RecipeStepItem({
    required this.order,
    required this.title,
    required this.instruction,
    this.tip,
  });

  Map<String, dynamic> toJson() => {
        'order': order,
        'title': title,
        'instruction': instruction,
        if (tip != null && tip!.isNotEmpty) 'tip': tip,
      };

  factory RecipeStepItem.fromJson(Map<String, dynamic> json, int fallbackOrder) {
    final rawOrder = json['order'];
    return RecipeStepItem(
      order: rawOrder is num ? rawOrder.toInt() : fallbackOrder,
      title: (json['title'] ?? 'Bước $fallbackOrder').toString(),
      instruction: (json['instruction'] ?? json['text'] ?? '').toString(),
      tip: json['tip']?.toString(),
    );
  }
}

class Recipe {
  final String id;
  final String title;
  final String subtitle;
  final String category; // 'food' | 'drink'
  final String cuisine;
  final int servings;
  final int prepMinutes;
  final int cookMinutes;
  final String difficulty;
  final String goldenRatioFormula;
  final String goldenRatioExplanation;
  final TasteProfile tasteProfile;
  final int harmonyScore; // 0..100
  final List<RecipeIngredient> ingredients;
  final List<RecipeStepItem> steps;
  final List<String> chefTips;
  final List<String> balanceFixes;
  final List<String> pairings;
  final String? createdAtIso;
  final bool isSample;

  const Recipe({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.cuisine,
    required this.servings,
    required this.prepMinutes,
    required this.cookMinutes,
    required this.difficulty,
    required this.goldenRatioFormula,
    required this.goldenRatioExplanation,
    required this.tasteProfile,
    required this.harmonyScore,
    required this.ingredients,
    required this.steps,
    this.chefTips = const [],
    this.balanceFixes = const [],
    this.pairings = const [],
    this.createdAtIso,
    this.isSample = false,
  });

  bool get isDrink => category == 'drink';

  String toReadableText({int? targetServings}) {
    final srv = targetServings ?? servings;
    final scale = servings > 0 ? srv / servings : 1.0;
    final buf = StringBuffer()
      ..writeln('$title ($cuisine)')
      ..writeln(subtitle)
      ..writeln()
      ..writeln('Tỷ lệ vàng: $goldenRatioFormula')
      ..writeln(goldenRatioExplanation)
      ..writeln('Điểm hài hòa vị giác: $harmonyScore/100')
      ..writeln('Khẩu phần: $srv ${isDrink ? 'ly' : 'phần'} | Thời gian: ${prepMinutes + cookMinutes} phút')
      ..writeln()
      ..writeln('NGUYÊN LIỆU:');
    for (final ing in ingredients) {
      final roleSuffix = ing.role.isNotEmpty ? ' [${ing.role}]' : '';
      buf.writeln('- ${ing.name}: ${ing.formatAmount(scale)}$roleSuffix');
    }
    buf
      ..writeln()
      ..writeln('CÁCH LÀM:');
    for (final step in steps) {
      buf.writeln('${step.order}. ${step.title}: ${step.instruction}');
    }
    if (chefTips.isNotEmpty) {
      buf
        ..writeln()
        ..writeln('MẸO ĐẦU BẾP:');
      for (final tip in chefTips) {
        buf.writeln('• $tip');
      }
    }
    if (balanceFixes.isNotEmpty) {
      buf
        ..writeln()
        ..writeln('SỬA NẾU LỆCH VỊ:');
      for (final fix in balanceFixes) {
        buf.writeln('• $fix');
      }
    }
    return buf.toString().trim();
  }

  String toSpeechSummary() {
    final buf = StringBuffer()
      ..writeln('Công thức $title, phong cách $cuisine.')
      ..writeln('Tỷ lệ vàng là $goldenRatioFormula. $goldenRatioExplanation')
      ..writeln('Các bước thực hiện:');
    for (final step in steps.take(6)) {
      buf.writeln('Bước ${step.order}, ${step.title}. ${step.instruction}');
    }
    return buf.toString();
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'category': category,
        'cuisine': cuisine,
        'servings': servings,
        'prep_minutes': prepMinutes,
        'cook_minutes': cookMinutes,
        'difficulty': difficulty,
        'golden_ratio_formula': goldenRatioFormula,
        'golden_ratio_explanation': goldenRatioExplanation,
        'taste_profile': tasteProfile.toJson(),
        'harmony_score': harmonyScore,
        'ingredients': ingredients.map((e) => e.toJson()).toList(),
        'steps': steps.map((e) => e.toJson()).toList(),
        'chef_tips': chefTips,
        'balance_fixes': balanceFixes,
        'pairings': pairings,
        'created_at': createdAtIso ?? DateTime.now().toIso8601String(),
        'is_sample': isSample,
      };

  factory Recipe.fromJson(Map<String, dynamic> json, {String? fallbackId}) {
    final rawIngredients = (json['ingredients'] as List?) ?? const [];
    final rawSteps = (json['steps'] as List?) ?? const [];
    List<String> toStringList(dynamic list) {
      if (list is List) {
        return list.map((e) => e.toString()).where((s) => s.trim().isNotEmpty).toList();
      }
      return const [];
    }

    final rawProfile = json['taste_profile'];
    final profileMap = rawProfile is Map
        ? Map<String, dynamic>.from(rawProfile)
        : <String, dynamic>{};

    return Recipe(
      id: (json['id'] ?? fallbackId ?? DateTime.now().microsecondsSinceEpoch.toString()).toString(),
      title: (json['title'] ?? 'Công thức Vị Vàng').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      category: (json['category'] == 'drink') ? 'drink' : 'food',
      cuisine: (json['cuisine'] ?? 'Quốc tế').toString(),
      servings: (json['servings'] is num) ? (json['servings'] as num).toInt().clamp(1, 50) : 2,
      prepMinutes: (json['prep_minutes'] is num) ? (json['prep_minutes'] as num).toInt() : 10,
      cookMinutes: (json['cook_minutes'] is num) ? (json['cook_minutes'] as num).toInt() : 15,
      difficulty: (json['difficulty'] ?? 'Trung bình').toString(),
      goldenRatioFormula: (json['golden_ratio_formula'] ?? 'Tỷ lệ cân bằng').toString(),
      goldenRatioExplanation: (json['golden_ratio_explanation'] ?? '').toString(),
      tasteProfile: TasteProfile.fromJson(profileMap),
      harmonyScore: (json['harmony_score'] is num)
          ? (json['harmony_score'] as num).toInt().clamp(0, 100)
          : 92,
      ingredients: rawIngredients
          .whereType<Map>()
          .map((m) => RecipeIngredient.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
      steps: rawSteps
          .asMap()
          .entries
          .where((e) => e.value is Map)
          .map((e) => RecipeStepItem.fromJson(
              Map<String, dynamic>.from(e.value as Map), e.key + 1))
          .toList(),
      chefTips: toStringList(json['chef_tips']),
      balanceFixes: toStringList(json['balance_fixes']),
      pairings: toStringList(json['pairings']),
      createdAtIso: json['created_at']?.toString(),
      isSample: json['is_sample'] == true,
    );
  }

  static String encodeList(List<Recipe> recipes) =>
      jsonEncode(recipes.map((r) => r.toJson()).toList());

  static List<Recipe> decodeList(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => Recipe.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {}
    return [];
  }
}

class ChatMessage {
  final String id;
  final bool isUser;
  final String text;
  final DateTime timestamp;

  const ChatMessage({
    required this.id,
    required this.isUser,
    required this.text,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'is_user': isUser,
        'text': text,
        'ts': timestamp.toIso8601String(),
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: (json['id'] ?? '').toString(),
        isUser: json['is_user'] == true,
        text: (json['text'] ?? '').toString(),
        timestamp: DateTime.tryParse((json['ts'] ?? '').toString()) ?? DateTime.now(),
      );
}

class AppSettings {
  final String apiKey;
  final String textModel;
  final String ttsModel;
  final String voiceName;

  const AppSettings({
    this.apiKey = '',
    this.textModel = 'gemini-4-hydrogen',
    this.ttsModel = 'gemini-3.8-flash-lite-tts',
    this.voiceName = 'Kore',
  });

  bool get hasApiKey => apiKey.trim().isNotEmpty;

  AppSettings copyWith({
    String? apiKey,
    String? textModel,
    String? ttsModel,
    String? voiceName,
  }) {
    return AppSettings(
      apiKey: apiKey ?? this.apiKey,
      textModel: textModel ?? this.textModel,
      ttsModel: ttsModel ?? this.ttsModel,
      voiceName: voiceName ?? this.voiceName,
    );
  }
}

/// Starter offline recipes demonstrating Golden Ratio of Taste right on launch.
final List<Recipe> kStarterRecipes = [
  const Recipe(
    id: 'sample-nuoc-mam',
    title: 'Nước mắm chua ngọt chuẩn vị',
    subtitle: 'Công thức nền bất bại cho bún chả, gỏi cuốn, nem rán và cơm tấm',
    category: 'food',
    cuisine: 'Việt Nam',
    servings: 4,
    prepMinutes: 8,
    cookMinutes: 0,
    difficulty: 'Dễ',
    goldenRatioFormula: '1 Mắm : 1 Đường : 1 Chua : 4 Nước ấm',
    goldenRatioExplanation:
        'Tỷ lệ 1:1:1:4 giúp vị mặn Umami của nước mắm được bo tròn bởi đường, nâng độ sáng nhờ axit chanh tươi và kéo giãn cân bằng bằng nước ấm.',
    tasteProfile: TasteProfile(
      sweet: 68,
      salty: 64,
      sour: 62,
      bitter: 8,
      umami: 78,
      aroma: 74,
    ),
    harmonyScore: 98,
    isSample: true,
    ingredients: [
      RecipeIngredient(
        name: 'Nước ấm (45–50°C)',
        amount: 120,
        unit: 'ml',
        role: 'Cân nền',
      ),
      RecipeIngredient(
        name: 'Nước mắm cốt ngon (35–40° đạm)',
        amount: 30,
        unit: 'ml',
        role: 'Mặn & Umami',
      ),
      RecipeIngredient(
        name: 'Đường cát trắng hoặc đường vàng nhạt',
        amount: 30,
        unit: 'g',
        role: 'Ngọt tròn',
      ),
      RecipeIngredient(
        name: 'Nước cốt chanh tươi (lọc hạt)',
        amount: 30,
        unit: 'ml',
        role: 'Chua sáng',
      ),
      RecipeIngredient(
        name: 'Tỏi băm nhuyễn',
        amount: 10,
        unit: 'g',
        role: 'Hương thơm',
      ),
      RecipeIngredient(
        name: 'Ớt sừng/ớt hiểm băm nhỏ',
        amount: 6,
        unit: 'g',
        role: 'Cay nhẹ',
      ),
    ],
    steps: [
      RecipeStepItem(
        order: 1,
        title: 'Hòa tan đường trước',
        instruction:
            'Khuấy tan hoàn toàn đường trong nước ấm trước khi thêm nguyên liệu khác để tỏi ớt dễ nổi đẹp.',
        tip: 'Nước quá nóng sẽ làm đắng tỏi và mất mùi thơm chanh tươi.',
      ),
      RecipeStepItem(
        order: 2,
        title: 'Khóa nền Umami',
        instruction: 'Rót nước mắm cốt vào, khuấy đều rồi chờ hỗn hợp nguội hẳn về nhiệt độ phòng.',
      ),
      RecipeStepItem(
        order: 3,
        title: 'Bổ sung chua và đánh thức hương',
        instruction:
            'Thêm nước cốt chanh tươi, nếm thử cân bằng rồi mới thả tỏi và ớt băm vào sau cùng.',
        tip: 'Nếu chấm bún chả, giảm 15 ml nước ấm để đậm hơn; nếu chan gỏi cuốn, giữ nguyên 1:1:1:4.',
      ),
    ],
    chefTips: [
      'Dùng nước cốt tắc (quất) thay 1/3 lượng chanh giúp hương vỏ citrus thơm sang hơn hẳn.',
      'Để tỏi nổi trên mặt chén, hãy băm thật khô ráo và chỉ cho vào khi hỗn hợp đã nguội hoàn toàn.',
    ],
    balanceFixes: [
      'Nếu hơi gắt mặn: thêm 15 ml nước ấm + 5 g đường.',
      'Nếu hơi nhạt chua: thêm 5 ml nước cốt chanh hoặc giấm gạo lên men.',
      'Nếu hơi gắt ngọt: thêm 5 ml nước mắm cốt.',
    ],
    pairings: ['Nem rán Hà Nội', 'Gỏi cuốn tôm thịt', 'Bún thịt nướng', 'Cơm tấm sườn'],
  ),
  const Recipe(
    id: 'sample-whiskey-sour',
    title: 'Whiskey Sour tỷ lệ vàng',
    subtitle: 'Cocktail kinh điển mượt bọt, sáng vị cam chanh, hậu gỗ sồi ấm áp',
    category: 'drink',
    cuisine: 'Quốc tế (Mỹ / Classic Bar)',
    servings: 1,
    prepMinutes: 5,
    cookMinutes: 0,
    difficulty: 'Dễ',
    goldenRatioFormula: '2 Rượu nền : 0.75 Chua : 0.75 Ngọt',
    goldenRatioExplanation:
        'Biến thể 8:3:3 từ Golden Ratio Sour (2:1:1) giúp độ cồn của Bourbon giữ được chiều sâu mà axit chanh tươi và syrup đường 1:1 không bị lấn át.',
    tasteProfile: TasteProfile(
      sweet: 58,
      salty: 5,
      sour: 62,
      bitter: 38,
      umami: 12,
      aroma: 88,
    ),
    harmonyScore: 97,
    isSample: true,
    ingredients: [
      RecipeIngredient(
        name: 'Bourbon Whiskey',
        amount: 60,
        unit: 'ml',
        role: 'Cốt rượu & Hương gỗ',
      ),
      RecipeIngredient(
        name: 'Nước cốt chanh vàng tươi',
        amount: 22.5,
        unit: 'ml',
        role: 'Chua sáng',
      ),
      RecipeIngredient(
        name: 'Syrup đường 1:1',
        amount: 22.5,
        unit: 'ml',
        role: 'Ngọt mượt',
      ),
      RecipeIngredient(
        name: 'Lòng trắng trứng tươi (hoặc Aquafaba)',
        amount: 15,
        unit: 'ml',
        role: 'Tạo cấu trúc bọt mịn',
      ),
      RecipeIngredient(
        name: 'Angostura Bitters',
        amount: 2,
        unit: 'giọt',
        role: 'Đắng & Thảo mộc',
      ),
    ],
    steps: [
      RecipeStepItem(
        order: 1,
        title: 'Dry Shake (lắc không đá)',
        instruction:
            'Cho toàn bộ nguyên liệu trừ Bitters vào shaker, lắc mạnh 12 giây không đá để đánh bông lớp bọt lòng trắng.',
      ),
      RecipeStepItem(
        order: 2,
        title: 'Wet Shake (lắc với đá già)',
        instruction:
            'Thêm đầy đá viên đặc, lắc tiếp 12–15 giây cho tới khi bình lạnh buốt và độ pha loãng đạt ~25%.',
      ),
      RecipeStepItem(
        order: 3,
        title: 'Double Strain & hoàn thiện hương',
        instruction:
            'Lọc kép ra ly Coupe ướp lạnh. Nhỏ 2 giọt Angostura Bitters lên lớp bọt kem và vẽ đường tròn mảnh.',
      ),
    ],
    chefTips: [
      'Luôn vắt chanh tươi ngay trước khi pha để giữ trọn tinh dầu thơm tự nhiên.',
      'Phiên bản không cồn (Mocktail): thay Bourbon bằng trà đen ủ lạnh đậm (cold brew) + 2 giọt tinh chất vani.',
    ],
    balanceFixes: [
      'Nếu hơi gắt chua: thêm 5 ml syrup đường.',
      'Nếu hơi ngọt gắt: thêm 5 ml cốt chanh tươi hoặc 1 giọt bitters.',
    ],
    pairings: ['Hạt hạnh nhân rang muối', 'Phô mai Cheddar ủ', 'Bánh tart cam cháy'],
  ),
  const Recipe(
    id: 'sample-ca-phe-muoi',
    title: 'Cà phê muối Huế chuẩn tỷ lệ',
    subtitle: 'Kem muối mặn nhẹ đánh bật hương cà phê rang đậm và vị béo ngậy',
    category: 'drink',
    cuisine: 'Việt Nam (Huế)',
    servings: 2,
    prepMinutes: 10,
    cookMinutes: 0,
    difficulty: 'Dễ',
    goldenRatioFormula: '3 Cà phê : 1.2 Sữa đặc : 2 Kem muối (0.8% muối)',
    goldenRatioExplanation:
        'Hàm lượng muối 0.8% trong lớp kem giúp ức chế thụ thể vị đắng gắt của Robusta, đồng thời khuếch đại vị ngọt caramel và hương ca cao tự nhiên.',
    tasteProfile: TasteProfile(
      sweet: 64,
      salty: 38,
      sour: 18,
      bitter: 58,
      umami: 20,
      aroma: 90,
    ),
    harmonyScore: 96,
    isSample: true,
    ingredients: [
      RecipeIngredient(
        name: 'Cà phê Robusta pha phin đậm',
        amount: 90,
        unit: 'ml',
        role: 'Đắng & Hương rang',
      ),
      RecipeIngredient(
        name: 'Sữa đặc có đường',
        amount: 36,
        unit: 'ml',
        role: 'Ngọt béo nền',
      ),
      RecipeIngredient(
        name: 'Whipping cream (35% béo)',
        amount: 60,
        unit: 'ml',
        role: 'Độ béo mượt',
      ),
      RecipeIngredient(
        name: 'Sữa tươi không đường lạnh',
        amount: 40,
        unit: 'ml',
        role: 'Loãng mịn lớp kem',
      ),
      RecipeIngredient(
        name: 'Muối biển tinh mịn',
        amount: 0.8,
        unit: 'g',
        role: 'Cân đắng & Nâng ngọt',
      ),
    ],
    steps: [
      RecipeStepItem(
        order: 1,
        title: 'Đánh kem muối bông mềm',
        instruction:
            'Đánh lạnh whipping cream, sữa tươi không đường và muối biển tới trạng thái sệt dẻo (soft peak) vẫn chảy được.',
        tip: 'Không đánh quá cứng như kem bánh vì sẽ khó hòa quyện khi uống.',
      ),
      RecipeStepItem(
        order: 2,
        title: 'Phân tầng ly',
        instruction:
            'Rót sữa đặc xuống đáy ly, thêm đá viên già đến 3/4 ly, sau đó rót nhẹ cà phê phin đậm lên trên.',
      ),
      RecipeStepItem(
        order: 3,
        title: 'Phủ kem muối & thưởng thức',
        instruction:
            'Rót lớp kem muối dày khoảng 2 cm lên mặt. Uống ngụm đầu trực tiếp qua lớp kem rồi mới khuấy nhẹ.',
      ),
    ],
    chefTips: [
      'Rang cà phê ở mức Medium-Dark để giữ nốt chocolate và caramel hợp nhất với kem muối.',
    ],
    balanceFixes: [
      'Nếu hơi mặn: thêm 10 ml sữa tươi không đường vào phần kem.',
      'Nếu hơi đắng gắt: thêm 5–8 ml sữa đặc.',
    ],
    pairings: ['Bánh croissant bơ', 'Bánh quy hạnh nhân', 'Mè xửng giòn'],
  ),
  const Recipe(
    id: 'sample-pho-nuoc-dung',
    title: 'Nước dùng Phở bò thanh trong',
    subtitle: 'Chiết xuất Umami sâu từ xương ống, ngọt dịu rau củ và ngũ hương vừa đủ',
    category: 'food',
    cuisine: 'Việt Nam (Hà Nội)',
    servings: 6,
    prepMinutes: 30,
    cookMinutes: 360,
    difficulty: 'Nâng cao',
    goldenRatioFormula: '1 kg Xương : 2.5 L Nước : 1% Muối tổng : 0.4% Đường phèn',
    goldenRatioExplanation:
        'Giữ độ mặn tổng ~1% (tính cả nước mắm nêm cuối) và đường phèn 0.4% để vị ngọt xương tự nhiên nổi bật mà không bị lợ.',
    tasteProfile: TasteProfile(
      sweet: 48,
      salty: 68,
      sour: 18,
      bitter: 14,
      umami: 94,
      aroma: 88,
    ),
    harmonyScore: 99,
    isSample: true,
    ingredients: [
      RecipeIngredient(
        name: 'Xương ống bò (đã chần sạch)',
        amount: 2000,
        unit: 'g',
        role: 'Umami & Gelatin',
      ),
      RecipeIngredient(
        name: 'Nước lọc lạnh',
        amount: 5000,
        unit: 'ml',
        role: 'Dung môi chiết xuất',
      ),
      RecipeIngredient(
        name: 'Hành tây & gừng nướng cháy cạnh',
        amount: 260,
        unit: 'g',
        role: 'Ngọt thanh & Khử mùi',
      ),
      RecipeIngredient(
        name: 'Hồi, quế, thảo quả, hạt mùi rang thơm',
        amount: 24,
        unit: 'g',
        role: 'Hương Phở đặc trưng',
      ),
      RecipeIngredient(
        name: 'Muối hạt tinh khiết',
        amount: 28,
        unit: 'g',
        role: 'Cân mặn nền',
      ),
      RecipeIngredient(
        name: 'Nước mắm cốt (nêm cuối)',
        amount: 45,
        unit: 'ml',
        role: 'Hậu Umami sâu',
      ),
      RecipeIngredient(
        name: 'Đường phèn vàng',
        amount: 20,
        unit: 'g',
        role: 'Ngọt dịu tròn vị',
      ),
    ],
    steps: [
      RecipeStepItem(
        order: 1,
        title: 'Chần sạch & rửa xương',
        instruction:
            'Đun sôi xương với vài lát gừng 8 phút, đổ bỏ toàn bộ nước đầu rồi rửa sạch từng khúc xương dưới vòi nước lạnh.',
      ),
      RecipeStepItem(
        order: 2,
        title: 'Ninh lửa liu riu 85–90°C',
        instruction:
            'Hầm xương với nước lạnh không đậy kín nắp, vớt bọt kỹ và giữ nước chỉ sủi tăm nhẹ trong 5–6 giờ để nước trong vắt.',
      ),
      RecipeStepItem(
        order: 3,
        title: 'Ủ gia vị nướng & nêm khóa vị',
        instruction:
            'Chỉ thả túi thảo mộc rang thơm trong 45 phút cuối để tránh đắng. Tắt bếp giảm nhiệt rồi mới nêm nước mắm cốt và đường phèn.',
      ),
    ],
    chefTips: [
      'Không đun sôi bùng vì mỡ sẽ nhũ hóa làm đục nước dùng.',
      'Chắt riêng 1 bát chanh tươi + ớt lát khi ăn để người dùng tự chỉnh đỉnh chua tươi.',
    ],
    balanceFixes: [
      'Nếu hơi nồng mùi thuốc bắc: bỏ túi gia vị ra ngay và châm thêm 300 ml nước nóng.',
      'Nếu hơi nhạt hậu vị: thêm 10 ml nước mắm cốt khi nước vừa giảm sôi.',
    ],
    pairings: ['Quẩy giòn', 'Tương ớt Bắc lên men', 'Chanh tươi & hành lá chần'],
  ),
];
