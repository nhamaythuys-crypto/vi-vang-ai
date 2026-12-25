import 'dart:convert';

enum UnitDisplayMode { both, metric, household }

class TasteProfile {
  final double sweet; // 0..100
  final double salty; // 0..100
  final double sour; // 0..100
  final double bitter; // 0..100
  final double umami; // 0..100
  final double aroma; // 0..100 (Cay / Thơm / Béo / Nồng độ tùy loại)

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

  static const TasteProfile balancedInfusion = TasteProfile(
    sweet: 45,
    salty: 5,
    sour: 30,
    bitter: 35,
    umami: 15,
    aroma: 90,
  );

  static TasteProfile defaultForCategory(String category) {
    switch (category) {
      case 'drink':
        return balancedDrink;
      case 'infusion':
        return balancedInfusion;
      default:
        return balancedFood;
    }
  }

  bool isCloseTo(TasteProfile other) {
    return (sweet - other.sweet).abs() < 0.5 &&
        (salty - other.salty).abs() < 0.5 &&
        (sour - other.sour).abs() < 0.5 &&
        (bitter - other.bitter).abs() < 0.5 &&
        (umami - other.umami).abs() < 0.5 &&
        (aroma - other.aroma).abs() < 0.5;
  }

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

  String toPromptSummary(String category) {
    if (category == 'infusion') {
      return 'Ngọt êm ${sweet.round()}/100, Chua dịu ${sour.round()}/100, Đắng/Chát ${bitter.round()}/100, Mặn cân ${salty.round()}/100, Hậu sâu ${umami.round()}/100, Hương & Nồng độ rượu ${aroma.round()}/100';
    }
    if (category == 'drink') {
      return 'Ngọt ${sweet.round()}/100, Chua ${sour.round()}/100, Đắng ${bitter.round()}/100, Mặn cân vị ${salty.round()}/100, Hậu vị sâu ${umami.round()}/100, Hương thơm/Nồng độ ${aroma.round()}/100';
    }
    return 'Ngọt ${sweet.round()}/100, Mặn ${salty.round()}/100, Chua ${sour.round()}/100, Đắng ${bitter.round()}/100, Umami ${umami.round()}/100, Cay/Thơm/Béo ${aroma.round()}/100';
  }
}

class InfusionGuide {
  final String baseSpirit; // Rượu nền & độ cồn khuyến nghị
  final String infusionRatio; // Tỷ lệ ngâm chuẩn
  final String agingDuration; // Thời gian ủ & lắc đảo
  final String storageTemp; // Nhiệt độ & ánh sáng bảo quản
  final String vesselPrep; // Cách tiệt trùng bình & sơ chế nguyên liệu
  final String filteringStep; // Khi nào lọc bã & đóng chai
  final String safetyNote; // Lưu ý an toàn & thưởng thức

  const InfusionGuide({
    required this.baseSpirit,
    required this.infusionRatio,
    required this.agingDuration,
    required this.storageTemp,
    this.vesselPrep = '',
    this.filteringStep = '',
    this.safetyNote = '',
  });

  Map<String, dynamic> toJson() => {
        'base_spirit': baseSpirit,
        'infusion_ratio': infusionRatio,
        'aging_duration': agingDuration,
        'storage_temp': storageTemp,
        'vessel_prep': vesselPrep,
        'filtering_step': filteringStep,
        'safety_note': safetyNote,
      };

  factory InfusionGuide.fromJson(Map<String, dynamic> json) => InfusionGuide(
        baseSpirit: (json['base_spirit'] ?? '').toString(),
        infusionRatio: (json['infusion_ratio'] ?? '').toString(),
        agingDuration: (json['aging_duration'] ?? '').toString(),
        storageTemp: (json['storage_temp'] ?? '').toString(),
        vesselPrep: (json['vessel_prep'] ?? '').toString(),
        filteringStep: (json['filtering_step'] ?? '').toString(),
        safetyNote: (json['safety_note'] ?? '').toString(),
      );
}

class RecipeIngredient {
  final String name;
  final double amount;
  final String unit;
  final String role; // Vai trò vị giác (vd: Tạo ngọt, Nền Umami, Gia vị thơm)
  final String? householdMeasure; // Quy đổi muỗng cà phê / muỗng canh / chén / cốc / ly
  final String? note;

  const RecipeIngredient({
    required this.name,
    required this.amount,
    required this.unit,
    this.role = '',
    this.householdMeasure,
    this.note,
  });

  static String _fmtNum(double val) {
    if (val <= 0) return '0';
    if (val >= 100) return '${val.round()}';
    if ((val - val.roundToDouble()).abs() < 0.06) return '${val.round()}';
    final s = val < 10 ? val.toStringAsFixed(1) : val.toStringAsFixed(0);
    return s.replaceAll(RegExp(r'\.0$'), '');
  }

  /// Smartly scales metric quantity (g, gram, ml, kg, l, lít, giọt...).
  String formatAmount(double scale) {
    final val = amount * scale;
    if (val <= 0) return unit;
    final lowerUnit = unit.trim().toLowerCase();
    if ((lowerUnit == 'g' || lowerUnit == 'gram') && val >= 1000) {
      return '${_fmtNum(val / 1000)} kg';
    }
    if (lowerUnit == 'ml' && val >= 1000) {
      return '${_fmtNum(val / 1000)} lít';
    }
    return '${_fmtNum(val)} $unit'.trim();
  }

  /// Converts metric weight/volume into everyday Vietnamese kitchen units:
  /// muỗng cà phê (tsp), muỗng canh (tbsp), chén ăn cơm (~200ml/g), cốc/ly (~240ml).
  String formatHouseholdAmount(double scale) {
    final val = amount * scale;
    if (val <= 0) {
      return (householdMeasure != null && householdMeasure!.isNotEmpty)
          ? householdMeasure!
          : unit;
    }

    // When scale == 1 and AI/author already gave a crisp household measure, prefer it
    if ((scale - 1.0).abs() < 0.01 &&
        householdMeasure != null &&
        householdMeasure!.trim().isNotEmpty) {
      return householdMeasure!.trim();
    }

    final u = unit.trim().toLowerCase();
    final lowerName = name.toLowerCase();

    // Volume (ml / lít)
    if (u == 'ml' || u == 'l' || u == 'lít' || u == 'lit') {
      final ml = (u == 'ml') ? val : val * 1000;
      if (ml < 2.5) return '~${_fmtNum(ml / 5)} muỗng cà phê (nhúm nhỏ)';
      if (ml < 12) return '≈ ${_fmtNum(ml / 5)} muỗng cà phê';
      if (ml < 90) return '≈ ${_fmtNum(ml / 15)} muỗng canh';
      if (ml < 220) return '≈ ${_fmtNum(ml / 200)} chén';
      return '≈ ${_fmtNum(ml / 240)} cốc / ly';
    }

    // Weight (g / gram / kg)
    if (u == 'g' || u == 'gram' || u == 'kg') {
      final g = (u == 'kg') ? val * 1000 : val;
      final isLightSpice = lowerName.contains('tiêu') ||
          lowerName.contains('bột ngọt') ||
          lowerName.contains('mì chính') ||
          lowerName.contains('muối') ||
          lowerName.contains('hạt nêm') ||
          lowerName.contains('bột') ||
          lowerName.contains('ngũ vị') ||
          lowerName.contains('ớt bột');
      if (g < 1.2) return '≈ 1–2 nhúm nhỏ';
      if (g < 12 || (isLightSpice && g < 18)) {
        final tsp = g / (isLightSpice ? 4.5 : 5.0);
        return '≈ ${_fmtNum(tsp)} muỗng cà phê';
      }
      if (g < 75) {
        final tbsp = g / 14.0;
        return '≈ ${_fmtNum(tbsp)} muỗng canh';
      }
      if (g < 220 &&
          (lowerName.contains('đường') ||
              lowerName.contains('gạo') ||
              lowerName.contains('bột') ||
              lowerName.contains('đậu') ||
              lowerName.contains('nước'))) {
        return '≈ ${_fmtNum(g / 180)} chén';
      }
      if (g >= 1000) return '${_fmtNum(g / 1000)} kg';
      return '${_fmtNum(g)} g';
    }

    // Otherwise scale plain householdMeasure if provided, else fallback to unit
    if (householdMeasure != null && householdMeasure!.trim().isNotEmpty) {
      return householdMeasure!.trim();
    }
    return formatAmount(scale);
  }

  String formatDisplay(double scale, UnitDisplayMode mode) {
    final metric = formatAmount(scale);
    final house = formatHouseholdAmount(scale);
    switch (mode) {
      case UnitDisplayMode.metric:
        return metric;
      case UnitDisplayMode.household:
        return house;
      case UnitDisplayMode.both:
        if (house.toLowerCase() == metric.toLowerCase()) return metric;
        return '$metric ($house)';
    }
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'amount': amount,
        'unit': unit,
        'role': role,
        if (householdMeasure != null && householdMeasure!.isNotEmpty)
          'household_measure': householdMeasure,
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
      householdMeasure: json['household_measure']?.toString(),
      note: json['note']?.toString(),
    );
  }
}

class RecipeStepItem {
  final int order;
  final String title;
  final String instruction;
  final String? timeLabel; // vd: '3–4 phút'
  final String? temperatureOrHeat; // vd: 'Lửa vừa nhỏ 140°C'
  final String? visualCue; // Dấu hiệu nhận biết đạt chuẩn
  final String? commonMistake; // Lỗi người mới hay mắc & cách tránh
  final String? tip;
  final int? durationSeconds; // Cho bộ đếm giờ trực tiếp trên bước

  const RecipeStepItem({
    required this.order,
    required this.title,
    required this.instruction,
    this.timeLabel,
    this.temperatureOrHeat,
    this.visualCue,
    this.commonMistake,
    this.tip,
    this.durationSeconds,
  });

  String toSpeechText() {
    final buf = StringBuffer()
      ..write('Bước $order: $title. ')
      ..write(instruction);
    if (temperatureOrHeat != null && temperatureOrHeat!.isNotEmpty) {
      buf.write(' Mức nhiệt: $temperatureOrHeat.');
    }
    if (visualCue != null && visualCue!.isNotEmpty) {
      buf.write(' Dấu hiệu đạt chuẩn: $visualCue.');
    }
    if (tip != null && tip!.isNotEmpty) {
      buf.write(' Mẹo nhỏ: $tip.');
    }
    return buf.toString();
  }

  Map<String, dynamic> toJson() => {
        'order': order,
        'title': title,
        'instruction': instruction,
        if (timeLabel != null && timeLabel!.isNotEmpty) 'time_label': timeLabel,
        if (temperatureOrHeat != null && temperatureOrHeat!.isNotEmpty)
          'temperature_or_heat': temperatureOrHeat,
        if (visualCue != null && visualCue!.isNotEmpty) 'visual_cue': visualCue,
        if (commonMistake != null && commonMistake!.isNotEmpty)
          'common_mistake': commonMistake,
        if (tip != null && tip!.isNotEmpty) 'tip': tip,
        if (durationSeconds != null && durationSeconds! > 0)
          'duration_seconds': durationSeconds,
      };

  factory RecipeStepItem.fromJson(Map<String, dynamic> json, int fallbackOrder) {
    final rawOrder = json['order'];
    final rawDur = json['duration_seconds'];
    int? durSec;
    if (rawDur is num && rawDur > 0) {
      durSec = rawDur.toInt();
    } else if (rawDur is String) {
      final parsed = int.tryParse(rawDur);
      if (parsed != null && parsed > 0) durSec = parsed;
    }
    return RecipeStepItem(
      order: rawOrder is num ? rawOrder.toInt() : fallbackOrder,
      title: (json['title'] ?? 'Bước $fallbackOrder').toString(),
      instruction: (json['instruction'] ?? json['text'] ?? '').toString(),
      timeLabel: json['time_label']?.toString(),
      temperatureOrHeat: json['temperature_or_heat']?.toString(),
      visualCue: json['visual_cue']?.toString(),
      commonMistake: json['common_mistake']?.toString(),
      tip: json['tip']?.toString(),
      durationSeconds: durSec,
    );
  }
}

class Recipe {
  final String id;
  final String title;
  final String subtitle;
  final String category; // 'food' | 'drink' | 'infusion'
  final String cuisine;
  final int servings;
  final int prepMinutes;
  final int cookMinutes;
  final String difficulty;
  final String goldenRatioFormula;
  final String goldenRatioExplanation;
  final TasteProfile tasteProfile;
  final int harmonyScore; // 0..100
  final List<String> equipment;
  final List<String> prepChecklist;
  final List<RecipeIngredient> ingredients;
  final List<RecipeStepItem> steps;
  final String? qualityCheck;
  final InfusionGuide? infusionGuide;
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
    this.equipment = const [],
    this.prepChecklist = const [],
    required this.ingredients,
    required this.steps,
    this.qualityCheck,
    this.infusionGuide,
    this.chefTips = const [],
    this.balanceFixes = const [],
    this.pairings = const [],
    this.createdAtIso,
    this.isSample = false,
  });

  bool get isDrink => category == 'drink';
  bool get isInfusion => category == 'infusion';

  String get servingUnit {
    if (isInfusion) return 'lít';
    if (isDrink) return 'ly';
    return 'phần';
  }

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
      ..writeln('Khẩu phần: $srv $servingUnit | Thời gian: ${prepMinutes + cookMinutes} phút');

    if (infusionGuide != null) {
      final g = infusionGuide!;
      buf
        ..writeln()
        ..writeln('HƯỚNG DẪN NGÂM Ủ:')
        ..writeln('- Rượu nền: ${g.baseSpirit}')
        ..writeln('- Tỷ lệ ngâm: ${g.infusionRatio}')
        ..writeln('- Thời gian ủ: ${g.agingDuration}')
        ..writeln('- Bảo quản: ${g.storageTemp}');
      if (g.safetyNote.isNotEmpty) buf.writeln('- Lưu ý an toàn: ${g.safetyNote}');
    }

    if (equipment.isNotEmpty) {
      buf
        ..writeln()
        ..writeln('DỤNG CỤ: ${equipment.join(', ')}');
    }

    buf
      ..writeln()
      ..writeln('NGUYÊN LIỆU & GIA VỊ:');
    for (final ing in ingredients) {
      final roleSuffix = ing.role.isNotEmpty ? ' [${ing.role}]' : '';
      buf.writeln(
          '- ${ing.name}: ${ing.formatDisplay(scale, UnitDisplayMode.both)}$roleSuffix');
    }
    buf
      ..writeln()
      ..writeln('QUY TRÌNH CHI TIẾT:');
    for (final step in steps) {
      buf.writeln('${step.order}. ${step.title}: ${step.instruction}');
      if (step.visualCue != null && step.visualCue!.isNotEmpty) {
        buf.writeln('   → Dấu hiệu đạt: ${step.visualCue}');
      }
      if (step.commonMistake != null && step.commonMistake!.isNotEmpty) {
        buf.writeln('   → Tránh lỗi: ${step.commonMistake}');
      }
    }
    if (qualityCheck != null && qualityCheck!.isNotEmpty) {
      buf
        ..writeln()
        ..writeln('KIỂM TRA CUỐI: $qualityCheck');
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
        ..writeln('CỨU MÓN NẾU LỆCH VỊ:');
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
        'equipment': equipment,
        'prep_checklist': prepChecklist,
        'ingredients': ingredients.map((e) => e.toJson()).toList(),
        'steps': steps.map((e) => e.toJson()).toList(),
        if (qualityCheck != null && qualityCheck!.isNotEmpty)
          'quality_check': qualityCheck,
        if (infusionGuide != null) 'infusion_guide': infusionGuide!.toJson(),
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

    final rawCategory = (json['category'] ?? 'food').toString();
    final safeCategory = (rawCategory == 'drink' || rawCategory == 'infusion')
        ? rawCategory
        : 'food';

    final rawProfile = json['taste_profile'];
    final profileMap = rawProfile is Map
        ? Map<String, dynamic>.from(rawProfile)
        : <String, dynamic>{};

    final rawInfusion = json['infusion_guide'];
    InfusionGuide? infusion;
    if (rawInfusion is Map) {
      infusion = InfusionGuide.fromJson(Map<String, dynamic>.from(rawInfusion));
    }

    return Recipe(
      id: (json['id'] ?? fallbackId ?? DateTime.now().microsecondsSinceEpoch.toString())
          .toString(),
      title: (json['title'] ?? 'Công thức Vị Vàng').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      category: safeCategory,
      cuisine: (json['cuisine'] ?? 'Quốc tế').toString(),
      servings: (json['servings'] is num)
          ? (json['servings'] as num).toInt().clamp(1, 50)
          : 2,
      prepMinutes:
          (json['prep_minutes'] is num) ? (json['prep_minutes'] as num).toInt() : 10,
      cookMinutes:
          (json['cook_minutes'] is num) ? (json['cook_minutes'] as num).toInt() : 15,
      difficulty: (json['difficulty'] ?? 'Trung bình').toString(),
      goldenRatioFormula:
          (json['golden_ratio_formula'] ?? 'Tỷ lệ cân bằng').toString(),
      goldenRatioExplanation:
          (json['golden_ratio_explanation'] ?? '').toString(),
      tasteProfile: TasteProfile.fromJson(profileMap),
      harmonyScore: (json['harmony_score'] is num)
          ? (json['harmony_score'] as num).toInt().clamp(0, 100)
          : 92,
      equipment: toStringList(json['equipment']),
      prepChecklist: toStringList(json['prep_checklist']),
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
      qualityCheck: json['quality_check']?.toString(),
      infusionGuide: infusion,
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
  final bool hasImage;

  const ChatMessage({
    required this.id,
    required this.isUser,
    required this.text,
    required this.timestamp,
    this.hasImage = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'is_user': isUser,
        'text': text,
        'ts': timestamp.toIso8601String(),
        'has_image': hasImage,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: (json['id'] ?? '').toString(),
        isUser: json['is_user'] == true,
        text: (json['text'] ?? '').toString(),
        timestamp:
            DateTime.tryParse((json['ts'] ?? '').toString()) ?? DateTime.now(),
        hasImage: json['has_image'] == true,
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

/// Starter offline recipes demonstrating Golden Ratio of Taste across Food, Trung Hoa, Drink & East-West Infusions.
final List<Recipe> kStarterRecipes = [
  const Recipe(
    id: 'sample-kung-pao',
    title: 'Gà Kung Pao Tứ Xuyên tỷ lệ vàng',
    subtitle: 'Má đùi gà mềm mọng, đậu phộng giòn rụm, sốt chua ngọt mặn tê cay bóng mượt',
    category: 'food',
    cuisine: 'Trung Hoa',
    servings: 2,
    prepMinutes: 15,
    cookMinutes: 10,
    difficulty: 'Trung bình',
    goldenRatioFormula: '2 Xì dầu : 2 Giấm đen : 1.5 Đường : 1 Rượu Thiệu Hưng',
    goldenRatioExplanation:
        'Cốt sốt "Lý Chi Vị" (vị vải) kinh điển Tứ Xuyên hòa quyện mặn Umami từ xì dầu & bột ngọt, vị chua thanh giấm đen, ngọt caramel và độ tê cay nhẹ của tiêu Tứ Xuyên.',
    tasteProfile: TasteProfile(
      sweet: 58,
      salty: 64,
      sour: 52,
      bitter: 18,
      umami: 86,
      aroma: 90,
    ),
    harmonyScore: 98,
    isSample: true,
    equipment: [
      'Chảo sâu lòng hoặc chảo wok đáy dày',
      '1 tô ướp thịt + 1 chén nhỏ pha sẵn sốt',
      'Cân điện tử hoặc bộ muỗng đo lường',
      'Rây lọc ráo dầu cho đậu phộng',
    ],
    prepChecklist: [
      'Cắt thịt gà thành khối vuông đều 1.8–2 cm để chín đồng đều',
      'Pha sẵn toàn bộ chén sốt trước khi bật bếp (vì xào lửa lớn rất nhanh)',
      'Đậu phộng bóc vỏ chiên nguội trước để giữ độ giòn lâu',
    ],
    ingredients: [
      RecipeIngredient(
        name: 'Má đùi gà không xương (cắt vuông 2 cm)',
        amount: 300,
        unit: 'g',
        role: 'Đạm chính mềm ngọt',
        householdMeasure: '≈ 2 má đùi vừa',
      ),
      RecipeIngredient(
        name: 'Đậu phộng rang giòn (bỏ vỏ)',
        amount: 60,
        unit: 'g',
        role: 'Bùi & giòn tương phản',
        householdMeasure: '≈ 4 muỗng canh',
      ),
      RecipeIngredient(
        name: 'Xì dầu (nước tương nhạt)',
        amount: 30,
        unit: 'ml',
        role: 'Nền mặn & Umami',
        householdMeasure: '2 muỗng canh',
      ),
      RecipeIngredient(
        name: 'Giấm đen Chinkiang (hoặc giấm gạo đen)',
        amount: 30,
        unit: 'ml',
        role: 'Chua thơm sâu',
        householdMeasure: '2 muỗng canh',
      ),
      RecipeIngredient(
        name: 'Đường cát trắng',
        amount: 22,
        unit: 'g',
        role: 'Ngọt cân chua cay',
        householdMeasure: '1.5 muỗng canh',
      ),
      RecipeIngredient(
        name: 'Dầu hào',
        amount: 15,
        unit: 'ml',
        role: 'Bóng sốt & Umami dày',
        householdMeasure: '1 muỗng canh',
      ),
      RecipeIngredient(
        name: 'Rượu nấu Thiệu Hưng',
        amount: 15,
        unit: 'ml',
        role: 'Khử tanh & thơm bếp Hoa',
        householdMeasure: '1 muỗng canh',
      ),
      RecipeIngredient(
        name: 'Bột ngọt (mì chính)',
        amount: 2,
        unit: 'g',
        role: 'Khuếch đại Umami',
        householdMeasure: '½ muỗng cà phê',
      ),
      RecipeIngredient(
        name: 'Tiêu đen xay mịn (ướp gà)',
        amount: 1.5,
        unit: 'g',
        role: 'Ấm thơm nền thịt',
        householdMeasure: '½ muỗng cà phê',
      ),
      RecipeIngredient(
        name: 'Hạt tiêu Tứ Xuyên (mắc khén / hoa tiêu)',
        amount: 3,
        unit: 'g',
        role: 'Tê thơm đặc trưng',
        householdMeasure: '1 muỗng cà phê',
      ),
      RecipeIngredient(
        name: 'Bột bắp (chia ướp gà và tạo sánh sốt)',
        amount: 14,
        unit: 'g',
        role: 'Khóa ẩm & áo sốt bóng',
        householdMeasure: '1 muỗng canh đầy',
      ),
      RecipeIngredient(
        name: 'Muối tinh (ướp gà)',
        amount: 2,
        unit: 'g',
        role: 'Cân mặn thớ thịt',
        householdMeasure: '⅓ muỗng cà phê',
      ),
      RecipeIngredient(
        name: 'Tỏi, gừng băm & đầu hành lá cắt khúc',
        amount: 35,
        unit: 'g',
        role: 'Nền hương xào',
        householdMeasure: '≈ 3 muỗng canh',
      ),
      RecipeIngredient(
        name: 'Ớt khô cắt khúc bỏ bớt hạt',
        amount: 8,
        unit: 'g',
        role: 'Cay thơm điểm nhấn',
        householdMeasure: '≈ 6–8 quả',
      ),
      RecipeIngredient(
        name: 'Dầu ăn (và 1 muỗng cà phê dầu mè cuối)',
        amount: 30,
        unit: 'ml',
        role: 'Dẫn nhiệt & tạo mùi thơm',
        householdMeasure: '2 muỗng canh',
      ),
    ],
    steps: [
      RecipeStepItem(
        order: 1,
        title: 'Ướp khóa ẩm thịt gà (Velveting)',
        instruction:
            'Trộn thịt gà với muối (⅓ muỗng cà phê), tiêu đen xay (½ muỗng cà phê), ½ muỗng canh rượu Thiệu Hưng, ½ muỗng canh xì dầu và 1 muỗng cà phê bột bắp. Bóp nhẹ 1 phút cho gà thấm rồi thêm 1 muỗng cà phê dầu ăn phủ ngoài, nghỉ 15 phút.',
        timeLabel: '15 phút',
        temperatureOrHeat: 'Nhiệt độ phòng',
        visualCue: 'Miếng gà bóng nhẹ, gia vị bám đều, không chảy nước dưới đáy tô.',
        commonMistake: 'Cho quá nhiều bột bắp khiến gà bị bết vón khi xào.',
        durationSeconds: 900,
      ),
      RecipeStepItem(
        order: 2,
        title: 'Pha sẵn chén sốt Tỷ lệ vàng',
        instruction:
            'Cho toàn bộ phần xì dầu còn lại, giấm đen, đường, dầu hào, bột ngọt (½ muỗng cà phê), phần rượu Thiệu Hưng còn lại, 1 muỗng cà phê bột bắp và 30 ml nước lọc vào chén. Khuấy tan hoàn toàn đường và bột.',
        timeLabel: '2 phút',
        temperatureOrHeat: 'Nguội',
        visualCue: 'Sốt đồng nhất màu nâu hổ phách, không còn cặn đường trắng dưới đáy.',
        commonMistake: 'Quên pha sẵn sốt khiến gà bị quá lửa khi đứng nêm từng chai gia vị.',
      ),
      RecipeStepItem(
        order: 3,
        title: 'Áp chảo gà lửa lớn vừa chín tới',
        instruction:
            'Làm nóng chảo với 1.5 muỗng canh dầu ăn tới khi mặt dầu gợn sóng nhẹ. Trải đều gà thành 1 lớp, giữ yên 45 giây rồi đảo nhanh tay thêm 2 phút cho gà chín ~85%. Vớt ra đĩa.',
        timeLabel: '3 phút',
        temperatureOrHeat: 'Lửa lớn (~190°C)',
        visualCue: 'Cạnh thịt gà hơi xém vàng nâu nhẹ, bên trong còn mọng nước.',
        commonMistake: 'Đảo ngay khi vừa thả gà làm ra nước và thịt bị luộc thay vì áp chảo.',
        durationSeconds: 180,
      ),
      RecipeStepItem(
        order: 4,
        title: 'Đánh thức hương tiêu Tứ Xuyên & ớt khô',
        instruction:
            'Hạ lửa vừa nhỏ, thêm ½ muỗng canh dầu ăn. Cho hoa tiêu vào rang 20 giây cho dậy mùi rồi thả ớt khô, tỏi, gừng vào đảo nhanh 30 giây.',
        timeLabel: '1 phút',
        temperatureOrHeat: 'Lửa vừa nhỏ (~135°C)',
        visualCue: 'Ớt khô chuyển đỏ sẫm bóng, mùi cay thơm xộc nhẹ lên mũi.',
        commonMistake: 'Để lửa lớn làm ớt khô cháy đen khiến món ăn bị đắng gắt.',
        durationSeconds: 60,
      ),
      RecipeStepItem(
        order: 5,
        title: 'Áo sốt bóng & trộn đậu phộng sau cùng',
        instruction:
            'Đổ gà và đầu hành lá vào chảo, khuấy lại chén sốt rồi rưới vòng quanh thành chảo. Đảo mạnh tay lửa lớn 30–40 giây. Tắt bếp rồi mới cho đậu phộng rang và 1 muỗng cà phê dầu mè, đảo 2 vòng và bày ra đĩa.',
        timeLabel: '1 phút',
        temperatureOrHeat: 'Lửa lớn rồi tắt bếp',
        visualCue: 'Sốt sệt dẻo bám kín từng miếng gà óng ánh như men gốm, không loãng đáy đĩa.',
        commonMistake: 'Cho đậu phộng vào sớm khi chảo còn nhiều nước sẽ làm ỉu ngay lập tức.',
        durationSeconds: 45,
      ),
    ],
    qualityCheck:
        'Cắt thử 1 miếng gà: trong trắng mọng nước, không hồng; vị nếm đầu tiên chua ngọt dịu, giữa lưỡi đậm Umami mặn vừa, hậu tê nhẹ thơm mùi tiêu Tứ Xuyên, đậu phộng kêu rôm rốp.',
    chefTips: [
      'Không có giấm đen Chinkiang có thể thay bằng 1.5 muỗng canh giấm gạo + ½ muỗng cà phê nước tương đậm.',
      'Rắc thêm ít hành lá cắt sợi khi ăn nóng với cơm trắng dẻo.',
    ],
    balanceFixes: [
      'Nếu hơi gắt chua: thêm ½ muỗng cà phê đường cát, đảo thêm 10 giây.',
      'Nếu quá cay hoặc tê: thêm 1 muỗng canh nước lọc + 1 muỗng cà phê mật ong.',
      'Nếu hơi nhạt: thêm ½ muỗng cà phê nước tương nhạt.',
    ],
    pairings: ['Cơm trắng gạo tám', 'Dưa leo đập dập trộn dầu mè', 'Trà Ô long nóng'],
  ),
  const Recipe(
    id: 'sample-ruou-mo',
    title: 'Rượu mơ vàng Tây Bắc (Umeshu kiểu Việt)',
    subtitle: 'Êm dịu cổ họng, hương mơ chín nồng nàn, cân bằng hoàn hảo vị chua chát ngọt',
    category: 'infusion',
    cuisine: 'Rượu hoa quả phương Đông',
    servings: 2,
    prepMinutes: 40,
    cookMinutes: 0,
    difficulty: 'Dễ',
    goldenRatioFormula: '1 kg Mơ : 0.7 kg Đường phèn : 1.5 L Rượu nếp 35–38°',
    goldenRatioExplanation:
        'Tỷ lệ 1 : 0.7 : 1.5 tạo độ ngọt dịu (~16–18° sau chiết xuất nước mơ) giúp tinh dầu vỏ mơ và axit hữu cơ trong thịt mơ hòa quyện mà không gắt cồn hay quá khé đường.',
    tasteProfile: TasteProfile(
      sweet: 64,
      salty: 2,
      sour: 48,
      bitter: 22,
      umami: 16,
      aroma: 94,
    ),
    harmonyScore: 99,
    isSample: true,
    infusionGuide: InfusionGuide(
      baseSpirit: 'Rượu gạo nếp chưng cất chuẩn sạch 35–38° (hoặc Shochu/Vodka 35°)',
      infusionRatio: '1 kg mơ tươi : 700 g đường phèn : 1.5 lít rượu',
      agingDuration: 'Tối thiểu 3 tháng (ngon nhất sau 6–12 tháng)',
      storageTemp: '18–24°C, nơi tối, thoáng mát, tránh nắng trực tiếp',
      vesselPrep: 'Bình thủy tinh nắp kín có gioăng silicon; tráng nước sôi 90°C & phơi khô hoàn toàn 100%.',
      filteringStep: 'Sau 6 tháng có thể chắt rượu sang chai tối màu hoặc giữ nguyên quả (tối đa 12 tháng để tránh đắng hạt).',
      safetyNote: 'Chỉ dùng rượu nguồn gốc rõ ràng, đã khử andehit; thưởng thức chừng mực, không dùng khi lái xe.',
    ),
    equipment: [
      'Bình thủy tinh 4–5 lít nắp kín',
      'Tăm tre nhọn (để khều cuống mơ)',
      'Khăn xô sạch thấm khô nước',
      'Vợt rây / vải lọc mịn khi chiết chai',
    ],
    prepChecklist: [
      'Chọn mơ má đào / mơ vàng ương vừa chín tới, cứng tay, KHÔNG dập nát',
      'Đảm bảo bình và quả mơ khô ráo tuyệt đối trước khi ngâm để tránh nổi váng',
    ],
    ingredients: [
      RecipeIngredient(
        name: 'Quả mơ tươi (mơ má đào / mơ vàng)',
        amount: 1000,
        unit: 'g',
        role: 'Hương thơm & vị chua thanh',
        householdMeasure: '≈ 1 kg (chọn quả đều)',
      ),
      RecipeIngredient(
        name: 'Đường phèn vàng hoặc trắng cục nhỏ',
        amount: 700,
        unit: 'g',
        role: 'Ngọt êm dịu & kéo chiết xuất',
        householdMeasure: '≈ 3.8 chén',
      ),
      RecipeIngredient(
        name: 'Rượu gạo nếp chuẩn 35–38°',
        amount: 1500,
        unit: 'ml',
        role: 'Rượu nền hòa tan tinh dầu',
        householdMeasure: '≈ 6.2 cốc / ly',
      ),
      RecipeIngredient(
        name: 'Muối hạt sạch (chỉ dùng nước rửa)',
        amount: 20,
        unit: 'g',
        role: 'Làm sạch bụi lông vỏ mơ',
        householdMeasure: '≈ 1.5 muỗng canh',
      ),
    ],
    steps: [
      RecipeStepItem(
        order: 1,
        title: 'Khử khuẩn bình thủy tinh',
        instruction:
            'Rửa sạch bình thủy tinh, tráng toàn bộ bên trong bằng nước nóng 80–90°C (tráng từ từ tránh sốc nhiệt). Úp ngược lên giá sạch và để khô hoàn toàn 100%.',
        timeLabel: '20 phút',
        temperatureOrHeat: 'Nước nóng 80–90°C',
        visualCue: 'Thành bình trong vắt, không còn bất kỳ giọt hơi nước nào bên trong.',
        commonMistake: 'Bình còn ẩm nước lã dễ gây lên men chua hỏng hoặc nổi váng trắng.',
        durationSeconds: 1200,
      ),
      RecipeStepItem(
        order: 2,
        title: 'Rửa, khều cuống & phơi ráo mơ',
        instruction:
            'Ngâm nhẹ mơ trong nước muối loãng 10 phút để rửa sạch lớp lông tơ. Vớt ra, dùng tăm tre khều sạch cuống đen ở đầu quả. Lau từng quả và phơi nơi thoáng gió tới khi ráo hẳn.',
        timeLabel: '30 phút',
        temperatureOrHeat: 'Gió thoáng mát (không phơi nắng gắt)',
        visualCue: 'Vỏ mơ khô lì, phần hốc cuống sạch đen và hoàn toàn ráo nước.',
        commonMistake: 'Không khều cuống sẽ làm rượu có vị chát ngái và màu đục.',
      ),
      RecipeStepItem(
        order: 3,
        title: 'Xếp tầng mơ – đường phèn đúng thứ tự',
        instruction:
            'Lót đáy bình 1 lớp mơ, xen kẽ 1 lớp đường phèn, lặp lại đều tay cho đến hết. Lớp trên cùng luôn kết thúc bằng đường phèn phủ kín mặt mơ.',
        timeLabel: '5 phút',
        temperatureOrHeat: 'Nhiệt độ phòng',
        visualCue: 'Các tầng mơ và đường xen đều, không dập nát vỏ quả.',
        commonMistake: 'Dùng đường cát trắng tinh luyện thường ngọt gắt và kém thơm hơn đường phèn.',
      ),
      RecipeStepItem(
        order: 4,
        title: 'Rót rượu nền & niêm phong ủ tối',
        instruction:
            'Rót từ từ rượu 35–38° dọc thành bình cho ngập toàn bộ mơ (chừa khoảng trống 3–4 cm dưới miệng bình). Đậy kín nắp, dán nhãn ghi ngày ngâm và đặt nơi mát tối.',
        timeLabel: '5 phút',
        temperatureOrHeat: '18–24°C, tránh ánh sáng',
        visualCue: 'Rượu trong, đường phèn bắt đầu tan nhẹ xuống đáy sau 1–2 ngày.',
        commonMistake: 'Mở nắp nếm thường xuyên trong tháng đầu làm bay hương và nhiễm vi sinh.',
      ),
      RecipeStepItem(
        order: 5,
        title: 'Lắc đảo nhẹ & chiết thành phẩm',
        instruction:
            'Trong 2 tuần đầu, cứ 3 ngày cầm bình xoay tròn nhẹ 10 giây để đường tan đều. Sau 3–6 tháng, rượu chuyển màu vàng hổ phách óng ánh, quả mơ hơi nhăn là đạt đỉnh.',
        timeLabel: '90–180 ngày',
        temperatureOrHeat: '18–24°C',
        visualCue: 'Rượu trong vắt màu mật ong hổ phách, thơm ngọt hương mơ chín, uống vào êm dịu.',
        commonMistake: 'Ngâm quá 12 tháng không tách quả có thể xuất hiện hậu vị đắng nhẹ từ hạt.',
      ),
    ],
    qualityCheck:
        'Rót 30 ml ra ly thủy tinh: màu vàng hổ phách sáng, hương mơ chín thanh không hắc cồn, nếm vào ngọt dịu đầu lưỡi, chua nhẹ giữa lưỡi, ấm êm cổ họng.',
    chefTips: [
      'Thưởng thức ngon nhất với 1 viên đá lớn (On the Rocks) hoặc pha 1 phần rượu mơ : 2 phần soda lạnh (Umeshu Highball).',
      'Xác quả mơ sau khi lọc có thể đem sên đường làm mứt ăn kèm bánh mì cực ngon.',
    ],
    balanceFixes: [
      'Nếu rượu hơi gắt cồn: để ủ thêm 2–3 tháng hoặc pha loãng với 1 phần nước đường phèn 1:1.',
      'Nếu quá ngọt: pha thêm 100–200 ml rượu nếp 38° để tăng độ khô sạch.',
    ],
    pairings: ['Hải sản hấp sả', 'Thịt nướng than hoa', 'Phô mai nhẹ & hạt rang'],
  ),
  const Recipe(
    id: 'sample-limoncello',
    title: 'Limoncello Ý chuẩn vị (Phương Tây)',
    subtitle: 'Tinh dầu vỏ chanh vàng tươi rực rỡ, hậu ngọt mượt mà khi uống lạnh -10°C',
    category: 'infusion',
    cuisine: 'Rượu mùi / Liqueur phương Tây',
    servings: 1,
    prepMinutes: 25,
    cookMinutes: 10,
    difficulty: 'Trung bình',
    goldenRatioFormula: 'Vỏ 5 Chanh vàng : 500 ml Vodka 40–50° : 500 ml Syrup (1 Đường : 1 Nước)',
    goldenRatioExplanation:
        'Rượu nền nồng độ cao trích ly tối đa tinh dầu limonene vàng thơm từ lớp vỏ ngoài, sau đó hạ dịu bằng syrup 1:1 về khoảng ~20–24% cồn để sánh mịn như nhung khi để ngăn đá.',
    tasteProfile: TasteProfile(
      sweet: 68,
      salty: 2,
      sour: 46,
      bitter: 28,
      umami: 5,
      aroma: 96,
    ),
    harmonyScore: 97,
    isSample: true,
    infusionGuide: InfusionGuide(
      baseSpirit: 'Vodka nguyên chất 40–50° (hoặc cồn thực phẩm trung tính pha loãng 60°)',
      infusionRatio: 'Vỏ 5–6 quả chanh vàng : 500 ml Vodka : 250 g đường + 250 ml nước',
      agingDuration: 'Ngâm vỏ 14–21 ngày, sau khi pha syrup nghỉ thêm 7 ngày',
      storageTemp: 'Ngâm ở 18–22°C nơi tối; thành phẩm trữ ngăn đá tủ lạnh (-10°C đến -4°C)',
      vesselPrep: 'Lọ thủy tinh 1 lít nắp kín đã tiệt trùng nước sôi và lau khô.',
      filteringStep: 'Lọc bỏ 100% vỏ chanh qua giấy lọc cà phê hoặc vải xô dày trước khi pha syrup.',
      safetyNote: 'Chỉ gọt lớp vỏ vàng ngoài cùng — tuyệt đối tránh cùi trắng (gây đắng gắt).',
    ),
    equipment: [
      'Dao bào vỏ mỏng (Y-peeler)',
      'Lọ thủy tinh 1 lít nắp kín',
      'Nồi nhỏ nấu syrup đường',
      'Phễu và giấy lọc cà phê / khăn xô dày',
    ],
    prepChecklist: [
      'Rửa sạch chanh vàng bằng nước ấm để loại bỏ lớp sáp bóng bảo quản',
      'Dùng dao bào thật mỏng chỉ lấy lớp vỏ vàng rực',
    ],
    ingredients: [
      RecipeIngredient(
        name: 'Chanh vàng tươi (chỉ lấy vỏ vàng ngoài)',
        amount: 5,
        unit: 'quả',
        role: 'Tinh dầu hương chanh rực rỡ',
        householdMeasure: '5 quả cỡ vừa',
      ),
      RecipeIngredient(
        name: 'Vodka nguyên chất (40–50°)',
        amount: 500,
        unit: 'ml',
        role: 'Chiết xuất tinh dầu',
        householdMeasure: '≈ 2 cốc / ly',
      ),
      RecipeIngredient(
        name: 'Nước lọc tinh khiết',
        amount: 320,
        unit: 'ml',
        role: 'Hạ độ cồn êm mịn',
        householdMeasure: '≈ 1.3 cốc / ly',
      ),
      RecipeIngredient(
        name: 'Đường cát trắng mịn',
        amount: 260,
        unit: 'g',
        role: 'Độ sánh & ngọt cân tinh dầu',
        householdMeasure: '≈ 1.4 chén',
      ),
    ],
    steps: [
      RecipeStepItem(
        order: 1,
        title: 'Gọt mỏng lớp vỏ vàng không dính cùi trắng',
        instruction:
            'Rửa sạch, lau khô chanh. Dùng dao bào gọt thật nhẹ chỉ lấy phần vỏ vàng bên ngoài. Nếu còn dính sợi cùi trắng mặt trong, dùng dao nhỏ gọt bỏ sạch.',
        timeLabel: '15 phút',
        temperatureOrHeat: 'Nguội',
        visualCue: 'Mặt trong dải vỏ hơi mờ vàng đồng nhất, không có mảng trắng dày.',
        commonMistake: 'Để dính cùi trắng sẽ làm chai rượu bị đắng gắt khó sửa.',
      ),
      RecipeStepItem(
        order: 2,
        title: 'Ngâm chiết xuất tinh dầu 14–21 ngày',
        instruction:
            'Cho toàn bộ vỏ chanh vào lọ thủy tinh, rót 500 ml Vodka ngập kín. Đậy kín, cất nơi tối mát và lắc nhẹ mỗi 2 ngày.',
        timeLabel: '14–21 ngày',
        temperatureOrHeat: '18–22°C, tránh nắng',
        visualCue: 'Vỏ chanh giòn khô, bạc màu dần; rượu chuyển sang màu vàng chanh rực rỡ.',
        commonMistake: 'Đặt gần cửa sổ có nắng làm tinh dầu bay hương và ngả màu xỉn.',
      ),
      RecipeStepItem(
        order: 3,
        title: 'Lọc kép tinh dầu chanh',
        instruction:
            'Dùng rây và khăn xô dày (hoặc giấy lọc cà phê) lọc bỏ sạch toàn bộ vỏ chanh và vụn nhỏ.',
        timeLabel: '5 phút',
        temperatureOrHeat: 'Nguội',
        visualCue: 'Chất lỏng vàng sáng trong trẻo không còn cặn vỏ.',
        commonMistake: 'Bóp mạnh vỏ chanh khi lọc làm lẫn vị đắng từ phần xơ trắng.',
      ),
      RecipeStepItem(
        order: 4,
        title: 'Nấu syrup đường và để nguội hoàn toàn',
        instruction:
            'Đun nước lọc và đường cát trên lửa vừa, khuấy tới khi tan hết (không cần sôi bùng lâu). Tắt bếp và chờ nguội hẳn về nhiệt độ phòng.',
        timeLabel: '15 phút',
        temperatureOrHeat: 'Lửa vừa (~80–95°C) rồi để nguội 25°C',
        visualCue: 'Syrup trong veo hơi sóng sánh nhẹ.',
        commonMistake: 'Đổ syrup nóng vào rượu làm bay cồn và đục vẩn tinh dầu quá mức.',
        durationSeconds: 300,
      ),
      RecipeStepItem(
        order: 5,
        title: 'Phối trộn & ủ lạnh ổn định vị',
        instruction:
            'Rót syrup đã nguội từ từ vào rượu chanh, khuấy đều. Đóng chai thủy tinh kín, cất ngăn mát/ngăn đá tối thiểu 7 ngày cho hương vị "hòa mượt" (lúc này rượu hơi ánh vàng đục mờ tự nhiên — đó là dấu hiệu tinh dầu thật rất ngon!).',
        timeLabel: '7 ngày',
        temperatureOrHeat: '-10°C đến 4°C',
        visualCue: 'Ánh vàng chanh sánh mịn, uống lạnh tê đầu lưỡi nhưng không đóng băng cứng.',
        commonMistake: 'Uống ngay khi vừa trộn dễ thấy vị cồn và đường tách lớp.',
      ),
    ],
    qualityCheck:
        'Mùi tinh dầu chanh tươi bùng nổ ngay khi mở nắp, uống ngụm nhỏ mát lạnh, hậu ngọt mượt mà không gắt họng.',
    chefTips: [
      'Pha cocktail Limoncello Spritz cực ngon: 60 ml Limoncello + 90 ml Prosecco/Champagne + 30 ml soda lạnh + nhánh bạc hà.',
    ],
    balanceFixes: [
      'Nếu hơi ngọt: thêm 30–50 ml Vodka lạnh.',
      'Nếu hơi gắt cồn: thêm 40 ml syrup đường 1:1 đã nguội.',
    ],
    pairings: ['Bánh Tiramisu', 'Hải sản nướng bơ tỏi', 'Phô mai Mascarpone & dâu tươi'],
  ),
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
    equipment: ['Chén tô sạch', 'Muỗng canh/cà phê đo lường', 'Rây nhỏ lọc hạt chanh'],
    prepChecklist: [
      'Băm tỏi và ớt thật khô ráo để dễ nổi trên mặt chén',
      'Vắt chanh lọc kỹ hạt để không bị đắng',
    ],
    ingredients: [
      RecipeIngredient(
        name: 'Nước ấm (45–50°C)',
        amount: 120,
        unit: 'ml',
        role: 'Cân nền',
        householdMeasure: '≈ 8 muỗng canh (½ chén)',
      ),
      RecipeIngredient(
        name: 'Nước mắm cốt ngon (35–40° đạm)',
        amount: 30,
        unit: 'ml',
        role: 'Mặn & Umami',
        householdMeasure: '2 muỗng canh',
      ),
      RecipeIngredient(
        name: 'Đường cát trắng hoặc đường vàng nhạt',
        amount: 30,
        unit: 'g',
        role: 'Ngọt tròn',
        householdMeasure: '2 muỗng canh',
      ),
      RecipeIngredient(
        name: 'Nước cốt chanh tươi (lọc hạt)',
        amount: 30,
        unit: 'ml',
        role: 'Chua sáng',
        householdMeasure: '2 muỗng canh',
      ),
      RecipeIngredient(
        name: 'Tỏi băm nhuyễn',
        amount: 10,
        unit: 'g',
        role: 'Hương thơm',
        householdMeasure: '2 muỗng cà phê',
      ),
      RecipeIngredient(
        name: 'Ớt sừng/ớt hiểm băm nhỏ',
        amount: 6,
        unit: 'g',
        role: 'Cay nhẹ',
        householdMeasure: '1 muỗng cà phê',
      ),
      RecipeIngredient(
        name: 'Bột ngọt (mì chính — tùy chọn)',
        amount: 1,
        unit: 'g',
        role: 'Bo hậu vị Umami',
        householdMeasure: '¼ muỗng cà phê',
      ),
    ],
    steps: [
      RecipeStepItem(
        order: 1,
        title: 'Hòa tan đường trước',
        instruction:
            'Khuấy tan hoàn toàn đường (và chút bột ngọt nếu dùng) trong nước ấm trước khi thêm nguyên liệu khác.',
        timeLabel: '1 phút',
        temperatureOrHeat: 'Nước ấm 45–50°C',
        visualCue: 'Nước trong suốt, không còn hạt đường lắng đáy.',
        commonMistake: 'Dùng nước sôi 100°C làm tỏi bị chín tái và chanh tiết tinh dầu đắng.',
      ),
      RecipeStepItem(
        order: 2,
        title: 'Khóa nền Umami & chờ nguội',
        instruction: 'Rót nước mắm cốt vào, khuấy đều rồi chờ hỗn hợp nguội hẳn về nhiệt độ phòng.',
        timeLabel: '5 phút',
        temperatureOrHeat: 'Để nguội 25°C',
        visualCue: 'Màu nâu vàng trong trẻo, thơm dịu mùi mắm cốt.',
        commonMistake: 'Thả tỏi ớt vào khi còn nóng khiến toàn bộ chìm hết xuống đáy.',
      ),
      RecipeStepItem(
        order: 3,
        title: 'Bổ sung chua và đánh thức hương',
        instruction:
            'Thêm nước cốt chanh tươi, nếm thử cân bằng rồi mới thả tỏi và ớt băm khô ráo vào sau cùng.',
        timeLabel: '2 phút',
        temperatureOrHeat: 'Nhiệt độ phòng',
        visualCue: 'Tỏi ớt nổi đều lấp lánh trên mặt chén, vị chua ngọt mặn hòa làm một.',
        commonMistake: 'Vắt chanh dính hạt hoặc ép quá kiệt vỏ gây đắng hậu vị.',
      ),
    ],
    qualityCheck:
        'Chấm thử đầu đũa: ngọt dịu trước, mặn Umami sâu ở giữa, chua sáng và thơm tỏi ớt gọn ở hậu.',
    chefTips: [
      'Dùng nước cốt tắc (quất) thay 1/3 lượng chanh giúp hương vỏ citrus thơm sang hơn hẳn.',
      'Để chấm bún chả, giảm 15 ml (1 muỗng canh) nước ấm để đậm vị hơn.',
    ],
    balanceFixes: [
      'Nếu hơi gắt mặn: thêm 1 muỗng canh nước ấm + 1 muỗng cà phê đường.',
      'Nếu hơi nhạt chua: thêm 1 muỗng cà phê nước cốt chanh hoặc giấm gạo lên men.',
      'Nếu hơi gắt ngọt: thêm 1 muỗng cà phê nước mắm cốt.',
    ],
    pairings: ['Nem rán Hà Nội', 'Gỏi cuốn tôm thịt', 'Bún thịt nướng', 'Cơm tấm sườn'],
  ),
  const Recipe(
    id: 'sample-whiskey-sour',
    title: 'Whiskey Sour tỷ lệ vàng',
    subtitle: 'Cocktail kinh điển mượt bọt, sáng vị cam chanh, hậu gỗ sồi ấm áp',
    category: 'drink',
    cuisine: 'Cocktail cổ điển',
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
    equipment: [
      'Bình lắc Cocktail Shaker (hoặc hũ thủy tinh nắp kín)',
      'Dụng cụ lọc kép (Strainer + rây mịn)',
      'Ly Coupe hoặc ly Old Fashioned ướp lạnh',
    ],
    prepChecklist: [
      'Cho ly vào ngăn mát/ướp đá trước khi pha 5 phút',
      'Vắt chanh vàng tươi ngay trước khi lắc',
    ],
    ingredients: [
      RecipeIngredient(
        name: 'Bourbon Whiskey',
        amount: 60,
        unit: 'ml',
        role: 'Cốt rượu & Hương gỗ',
        householdMeasure: '4 muỗng canh',
      ),
      RecipeIngredient(
        name: 'Nước cốt chanh vàng tươi',
        amount: 22.5,
        unit: 'ml',
        role: 'Chua sáng',
        householdMeasure: '1.5 muỗng canh',
      ),
      RecipeIngredient(
        name: 'Syrup đường 1:1',
        amount: 22.5,
        unit: 'ml',
        role: 'Ngọt mượt',
        householdMeasure: '1.5 muỗng canh',
      ),
      RecipeIngredient(
        name: 'Lòng trắng trứng tươi (hoặc Aquafaba)',
        amount: 15,
        unit: 'ml',
        role: 'Tạo cấu trúc bọt mịn',
        householdMeasure: '1 muỗng canh',
      ),
      RecipeIngredient(
        name: 'Angostura Bitters',
        amount: 2,
        unit: 'giọt',
        role: 'Đắng & Thảo mộc',
        householdMeasure: '2 giọt (hoặc ¼ thìa nhỏ)',
      ),
      RecipeIngredient(
        name: 'Muối tinh (tùy chọn nâng hương)',
        amount: 0.2,
        unit: 'g',
        role: 'Bo vị chua gắt',
        householdMeasure: '1 nhúm cực nhỏ',
      ),
    ],
    steps: [
      RecipeStepItem(
        order: 1,
        title: 'Dry Shake (lắc không đá)',
        instruction:
            'Cho Bourbon, nước cốt chanh, syrup, lòng trắng trứng và nhúm muối cực nhỏ vào shaker. Đậy thật chặt và lắc mạnh 12 giây không đá.',
        timeLabel: '12 giây',
        temperatureOrHeat: 'Nhiệt độ phòng',
        visualCue: 'Hỗn hợp chuyển trắng sữa sủi bọt xốp mịn.',
        commonMistake: 'Giữ nắp shaker lỏng khiến áp suất đẩy bung nắp khi lắc trứng.',
        durationSeconds: 15,
      ),
      RecipeStepItem(
        order: 2,
        title: 'Wet Shake (lắc với đá già)',
        instruction:
            'Thêm đầy đá viên đặc (ít rỗng), đóng nắp và lắc mạnh dứt khoát 12–15 giây để làm lạnh sâu và đạt độ pha loãng ~25%.',
        timeLabel: '15 giây',
        temperatureOrHeat: 'Lạnh buốt (~0°C)',
        visualCue: 'Vỏ bình shaker phủ lớp sương lạnh buốt tay.',
        commonMistake: 'Lắc quá ít làm cocktail gắt cồn; lắc quá lâu (30s+) làm nhạt đá.',
        durationSeconds: 15,
      ),
      RecipeStepItem(
        order: 3,
        title: 'Lọc kép & tạo hương Bitters',
        instruction:
            'Rót qua cả strainer và rây lọc mịn vào ly Coupe đã ướp lạnh. Nhỏ 2 giọt Angostura Bitters lên lớp bọt kem trắng và dùng tăm vẽ đường vòng nhẹ.',
        timeLabel: '30 giây',
        temperatureOrHeat: 'Phục vụ lạnh ngay',
        visualCue: 'Lớp bọt dày 1.5 cm mịn như nhung, không có dăm đá.',
        commonMistake: 'Quên lọc kép khiến bọt lợn cợn vụn đá nhỏ.',
      ),
    ],
    qualityCheck:
        'Ngụm đầu chạm lớp bọt mượt thơm mùi thảo mộc bitters, tiếp đến là chua chanh sáng cân bằng ngọt syrup và hậu gỗ sồi ấm.',
    chefTips: [
      'Phiên bản không cồn (Mocktail): thay Bourbon bằng trà đen ủ lạnh đậm + 2 giọt tinh chất vani.',
    ],
    balanceFixes: [
      'Nếu hơi gắt chua: thêm 1 muỗng cà phê syrup đường.',
      'Nếu hơi ngọt gắt: thêm 1 muỗng cà phê cốt chanh tươi hoặc 1 giọt bitters.',
    ],
    pairings: ['Hạt hạnh nhân rang muối', 'Phô mai Cheddar ủ', 'Bánh tart cam cháy'],
  ),
  const Recipe(
    id: 'sample-ca-phe-muoi',
    title: 'Cà phê muối Huế chuẩn tỷ lệ',
    subtitle: 'Kem muối mặn nhẹ đánh bật hương cà phê rang đậm và vị béo ngậy',
    category: 'drink',
    cuisine: 'Cà phê đặc sản',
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
    equipment: ['Phin cà phê nhôm', 'Máy đánh cầm tay (hoặc phới lồng)', '2 ly thủy tinh cao'],
    prepChecklist: ['Ướp lạnh whipping cream và sữa tươi trước khi đánh 30 phút'],
    ingredients: [
      RecipeIngredient(
        name: 'Cà phê Robusta pha phin đậm',
        amount: 90,
        unit: 'ml',
        role: 'Đắng & Hương rang',
        householdMeasure: '6 muỗng canh',
      ),
      RecipeIngredient(
        name: 'Sữa đặc có đường',
        amount: 36,
        unit: 'ml',
        role: 'Ngọt béo nền',
        householdMeasure: '≈ 2.5 muỗng canh',
      ),
      RecipeIngredient(
        name: 'Whipping cream (35% béo)',
        amount: 60,
        unit: 'ml',
        role: 'Độ béo mượt',
        householdMeasure: '4 muỗng canh',
      ),
      RecipeIngredient(
        name: 'Sữa tươi không đường lạnh',
        amount: 40,
        unit: 'ml',
        role: 'Loãng mịn lớp kem',
        householdMeasure: '≈ 2.5 muỗng canh',
      ),
      RecipeIngredient(
        name: 'Muối biển tinh mịn',
        amount: 0.8,
        unit: 'g',
        role: 'Cân đắng & Nâng ngọt',
        householdMeasure: '¼ muỗng cà phê gạt',
      ),
    ],
    steps: [
      RecipeStepItem(
        order: 1,
        title: 'Đánh kem muối bông mềm',
        instruction:
            'Cho whipping cream, sữa tươi không đường và muối biển vào ca lạnh. Đánh tốc độ vừa khoảng 45–60 giây cho tới khi kem sệt dẻo nhưng vẫn chảy thành dải.',
        timeLabel: '1 phút',
        temperatureOrHeat: 'Lạnh 4–8°C',
        visualCue: 'Kem bóng mượt, nhấc phới lên thấy chảy mềm thành dòng đặc như sữa chua uống.',
        commonMistake: 'Đánh quá tay thành kem đặc cứng như kem bánh, không hòa quyện khi uống.',
        durationSeconds: 60,
      ),
      RecipeStepItem(
        order: 2,
        title: 'Phân tầng ly đẹp mắt',
        instruction:
            'Rót sữa đặc xuống đáy ly, thêm đá viên già đến 3/4 ly, sau đó rót nhẹ cà phê phin đậm qua lưng muỗng.',
        timeLabel: '1 phút',
        temperatureOrHeat: 'Đá lạnh',
        visualCue: 'Ba tầng rõ nét: sữa trắng dưới, cà phê nâu giữa.',
        commonMistake: 'Rót cà phê còn quá nóng làm đá tan loãng ngay.',
      ),
      RecipeStepItem(
        order: 3,
        title: 'Phủ kem muối & thưởng thức',
        instruction:
            'Rót lớp kem muối dày khoảng 2 cm lên mặt. Uống ngụm đầu trực tiếp qua lớp kem rồi mới khuấy nhẹ để cảm nhận trọn tầng vị.',
        timeLabel: '30 giây',
        temperatureOrHeat: 'Phục vụ lạnh ngay',
        visualCue: 'Lớp kem nổi dày mịn mượt không bị chìm vào đá.',
        commonMistake: 'Khuấy tung ngay lập tức sẽ làm mất hiệu ứng tương phản mặn-béo-đắng.',
      ),
    ],
    qualityCheck:
        'Ngụm đầu béo mặn thanh nhẹ, gặp ngay hương cà phê rang đậm hậu ngọt dịu tự nhiên.',
    chefTips: ['Rang cà phê ở mức Medium-Dark giúp nốt chocolate và caramel nổi bật nhất.'],
    balanceFixes: [
      'Nếu hơi mặn: thêm 1 muỗng canh sữa tươi không đường vào phần kem.',
      'Nếu hơi đắng gắt: thêm 1 muỗng cà phê sữa đặc.',
    ],
    pairings: ['Bánh croissant bơ', 'Bánh quy hạnh nhân', 'Mè xửng giòn'],
  ),
  const Recipe(
    id: 'sample-pho-nuoc-dung',
    title: 'Nước dùng Phở bò thanh trong',
    subtitle: 'Chiết xuất Umami sâu từ xương ống, ngọt dịu rau củ và ngũ hương vừa đủ',
    category: 'food',
    cuisine: 'Việt Nam',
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
    equipment: ['Nồi hầm sâu 8–10 lít', 'Túi vải đựng gia vị nướng', 'Vợt hớt bọt lưới mịn'],
    prepChecklist: ['Ngâm xương nước lạnh 30 phút trước khi chần để ra bớt máu đục'],
    ingredients: [
      RecipeIngredient(
        name: 'Xương ống bò (đã chần sạch)',
        amount: 2000,
        unit: 'g',
        role: 'Umami & Gelatin',
        householdMeasure: '2 kg',
      ),
      RecipeIngredient(
        name: 'Nước lọc lạnh',
        amount: 5000,
        unit: 'ml',
        role: 'Dung môi chiết xuất',
        householdMeasure: '5 lít (≈ 20 cốc)',
      ),
      RecipeIngredient(
        name: 'Hành tây & gừng nướng cháy cạnh',
        amount: 260,
        unit: 'g',
        role: 'Ngọt thanh & Khử mùi',
        householdMeasure: '2 củ hành tây + 1 củ gừng lớn',
      ),
      RecipeIngredient(
        name: 'Hồi, quế, thảo quả, hạt mùi rang thơm',
        amount: 24,
        unit: 'g',
        role: 'Hương Phở đặc trưng',
        householdMeasure: '≈ 1 túi gia vị nhỏ',
      ),
      RecipeIngredient(
        name: 'Muối hạt tinh khiết',
        amount: 28,
        unit: 'g',
        role: 'Cân mặn nền',
        householdMeasure: '≈ 2 muỗng canh',
      ),
      RecipeIngredient(
        name: 'Nước mắm cốt (nêm cuối)',
        amount: 45,
        unit: 'ml',
        role: 'Hậu Umami sâu',
        householdMeasure: '3 muỗng canh',
      ),
      RecipeIngredient(
        name: 'Đường phèn vàng',
        amount: 20,
        unit: 'g',
        role: 'Ngọt dịu tròn vị',
        householdMeasure: '≈ 1.5 muỗng canh',
      ),
    ],
    steps: [
      RecipeStepItem(
        order: 1,
        title: 'Chần sạch & rửa xương',
        instruction:
            'Đun sôi xương với vài lát gừng 8 phút, đổ bỏ toàn bộ nước đầu rồi rửa sạch từng khúc xương dưới vòi nước lạnh.',
        timeLabel: '12 phút',
        temperatureOrHeat: 'Lửa lớn sôi 100°C',
        visualCue: 'Máu thừa nổi thành bọt nâu đã được loại bỏ hoàn toàn.',
        commonMistake: 'Bỏ qua bước rửa lại sau khi chần làm nước dùng bị đục và hôi.',
        durationSeconds: 480,
      ),
      RecipeStepItem(
        order: 2,
        title: 'Ninh lửa liu riu 85–90°C',
        instruction:
            'Hầm xương với nước lạnh không đậy kín nắp, vớt bọt kỹ và giữ nước chỉ sủi tăm nhẹ trong 5–6 giờ.',
        timeLabel: '5–6 giờ',
        temperatureOrHeat: 'Lửa nhỏ nhất 85–90°C',
        visualCue: 'Nước trong vắt màu vàng rơm nhạt, chỉ có vài bọt tăm nhỏ lăn tăn.',
        commonMistake: 'Đun sôi bùng khiến mỡ nhũ hóa làm nước dùng đục ngầu như sữa.',
      ),
      RecipeStepItem(
        order: 3,
        title: 'Ủ gia vị nướng & nêm khóa vị',
        instruction:
            'Thả túi thảo mộc rang thơm trong 45 phút cuối rồi vớt bỏ ngay. Tắt bếp giảm nhiệt rồi mới nêm nước mắm cốt và đường phèn.',
        timeLabel: '45 phút',
        temperatureOrHeat: 'Lửa liu riu 85°C',
        visualCue: 'Hương phở thanh thoát lan tỏa nhẹ, không gắt mùi thuốc bắc.',
        commonMistake: 'Nêm nước mắm rồi đun sôi lâu làm nước bị chua nhẹ và mất mùi thơm.',
        durationSeconds: 2700,
      ),
    ],
    qualityCheck:
        'Nước trong soi thấy đáy tô, mùi quế hồi dịu thanh, húp muỗng đầu ngọt xương sâu không lợ.',
    chefTips: [
      'Chắt riêng 1 bát chanh tươi + ớt lát khi ăn để người dùng tự chỉnh đỉnh chua tươi.',
    ],
    balanceFixes: [
      'Nếu hơi nồng mùi thuốc bắc: bỏ túi gia vị ra ngay và châm thêm 300 ml nước nóng.',
      'Nếu hơi nhạt hậu vị: thêm 1 muỗng canh nước mắm cốt khi nước vừa giảm sôi.',
    ],
    pairings: ['Quẩy giòn', 'Tương ớt Bắc lên men', 'Chanh tươi & hành lá chần'],
  ),
];
