import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../data/culinary_catalog.dart';
import '../models/recipe.dart';
import '../theme.dart';

class StudioScreen extends StatefulWidget {
  final AppSettings settings;
  final bool isGenerating;
  final bool isRecordingPrompt;
  final bool isTranscribingPrompt;
  final List<Recipe> sampleRecipes;
  final Future<void> Function({
    required String prompt,
    required String category,
    required String cuisineOrStyle,
    required String cookingStyle,
    required int servings,
    required TasteProfile targetTaste,
    Uint8List? imageBytes,
    String imageMimeType,
    String imageAnalysisMode,
  }) onGenerate;
  final Future<String?> Function() onToggleVoicePrompt;
  final void Function(Recipe recipe) onOpenRecipe;
  final VoidCallback onOpenSettings;

  const StudioScreen({
    super.key,
    required this.settings,
    required this.isGenerating,
    required this.isRecordingPrompt,
    required this.isTranscribingPrompt,
    required this.sampleRecipes,
    required this.onGenerate,
    required this.onToggleVoicePrompt,
    required this.onOpenRecipe,
    required this.onOpenSettings,
  });

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> {
  final TextEditingController _promptCtrl = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  String _category = 'food'; // 'food' | 'drink' | 'infusion'
  int _servings = 2;
  String _selectedCuisine = kFoodCuisines.first;
  String _selectedStyle = 'Chuẩn vị gốc';
  bool _showTasteTuning = false;
  TasteProfile _targetTaste = TasteProfile.balancedFood;

  Uint8List? _imageBytes;
  String _imageMimeType = 'image/jpeg';
  String _imageAnalysisMode = 'dish'; // 'dish' | 'ingredients'

  static const _cookingStyles = [
    'Chuẩn vị gốc',
    'Chi tiết cho người mới',
    'Tối giản tại nhà',
    'Fine dining / Signature',
    'Ít đường / Healthy',
  ];

  @override
  void dispose() {
    _promptCtrl.dispose();
    super.dispose();
  }

  List<String> get _currentTabs {
    switch (_category) {
      case 'drink':
        return kDrinkStyles;
      case 'infusion':
        return kInfusionStyles;
      default:
        return kFoodCuisines;
    }
  }

  String get _servingUnit {
    if (_category == 'infusion') return 'lít';
    if (_category == 'drink') return 'ly';
    return 'phần';
  }

  TasteProfile get _defaultTaste => TasteProfile.defaultForCategory(_category);

  bool get _isTasteModified => !_targetTaste.isCloseTo(_defaultTaste);

  void _switchCategory(String category) {
    setState(() {
      _category = category;
      _selectedCuisine = _currentTabs.first;
      _targetTaste = TasteProfile.defaultForCategory(category);
      _servings = category == 'drink' ? 1 : 2;
    });
  }

  void _resetTasteToDefault() {
    setState(() {
      _targetTaste = _defaultTaste;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        duration: Duration(seconds: 2),
        content: Text('Đã đưa 6 trục vị giác về Tỷ lệ vàng mặc định'),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 84,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final lower = picked.path.toLowerCase();
      String mime = 'image/jpeg';
      if (lower.endsWith('.png')) {
        mime = 'image/png';
      } else if (lower.endsWith('.webp')) {
        mime = 'image/webp';
      }
      if (!mounted) return;
      setState(() {
        _imageBytes = bytes;
        _imageMimeType = mime;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.terracotta,
          content: Text('Không mở được ảnh: $e'),
        ),
      );
    }
  }

  Future<void> _handleGenerate() async {
    final prompt = _promptCtrl.text.trim();
    if (prompt.isEmpty && _imageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Hãy nhập tên món/đồ uống, nói bằng micro, chọn gợi ý đặc trưng hoặc đính kèm 1 tấm ảnh nhé.',
          ),
        ),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    await widget.onGenerate(
      prompt: prompt,
      category: _category,
      cuisineOrStyle: _selectedCuisine,
      cookingStyle: _selectedStyle,
      servings: _servings,
      targetTaste: _targetTaste,
      imageBytes: _imageBytes,
      imageMimeType: _imageMimeType,
      imageAnalysisMode: _imageAnalysisMode,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = _currentTabs;
    final suggestions =
        kSignatureSuggestions[_selectedCuisine] ?? const <String>[];
    final isDrink = _category == 'drink';
    final isInfusion = _category == 'infusion';

    final filteredSamples = widget.sampleRecipes.where((r) {
      if (_category == 'food') return r.category == 'food';
      if (_category == 'drink') return r.category == 'drink';
      return r.category == 'infusion';
    }).toList();
    final samplesToShow =
        filteredSamples.isNotEmpty ? filteredSamples : widget.sampleRecipes;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        // Editorial Hero Header
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.espresso, Color(0xFF3A2A1A)],
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.goldBright.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.auto_awesome_rounded,
                            size: 13, color: AppColors.goldBright),
                        SizedBox(width: 5),
                        Text(
                          'TỶ LỆ VÀNG · v1.1',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: AppColors.goldBright,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!widget.settings.hasApiKey)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFFBE7B5),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: widget.onOpenSettings,
                      icon: const Icon(Icons.key_rounded, size: 15),
                      label: const Text('Gắn API key',
                          style: TextStyle(fontSize: 12)),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Sáng tạo mọi món ăn, thức uống & rượu ngâm Đông – Tây',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.24,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Chụp ảnh phân tích công thức · đầy đủ gia vị & đơn vị muỗng/chén/g/ml · hướng dẫn chi tiết cho người mới.',
                style: TextStyle(
                  fontSize: 12.8,
                  color: Colors.white.withValues(alpha: 0.8),
                  height: 1.38,
                ),
              ),
              const SizedBox(height: 16),
              // 3-way Segmented Switch
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _ModeTab(
                        label: 'Món ăn',
                        icon: Icons.restaurant_rounded,
                        selected: _category == 'food',
                        onTap: () => _switchCategory('food'),
                      ),
                    ),
                    Expanded(
                      child: _ModeTab(
                        label: 'Thức uống',
                        icon: Icons.local_bar_rounded,
                        selected: _category == 'drink',
                        onTap: () => _switchCategory('drink'),
                      ),
                    ),
                    Expanded(
                      child: _ModeTab(
                        label: 'Ngâm rượu',
                        icon: Icons.wine_bar_rounded,
                        selected: _category == 'infusion',
                        onTap: () => _switchCategory('infusion'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Multimodal Photo Recipe Analyzer Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.camera_enhance_rounded,
                        size: 18, color: AppColors.goldDeep),
                    SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Phân tích ảnh → Công thức Tỷ lệ vàng',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Chụp món/ly đồ uống hoặc nguyên liệu sẵn có trong bếp để AI tự lên công thức chuẩn vị.',
                  style: TextStyle(
                      fontSize: 12, color: AppColors.textSecondary, height: 1.3),
                ),
                const SizedBox(height: 10),
                if (_imageBytes == null)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickImage(ImageSource.camera),
                          icon: const Icon(Icons.photo_camera_rounded,
                              size: 18, color: AppColors.goldDeep),
                          label: const Text('Chụp ảnh',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickImage(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_rounded,
                              size: 18, color: AppColors.herb),
                          label: const Text('Tải ảnh từ máy',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  )
                else ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.memory(
                          _imageBytes!,
                          width: 92,
                          height: 92,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Chế độ phân tích ảnh:',
                              style: TextStyle(
                                  fontSize: 12.2, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                ChoiceChip(
                                  label: const Text('Tái tạo món/ly',
                                      style: TextStyle(fontSize: 11.5)),
                                  selected: _imageAnalysisMode == 'dish',
                                  selectedColor: AppColors.espresso,
                                  labelStyle: TextStyle(
                                    color: _imageAnalysisMode == 'dish'
                                        ? Colors.white
                                        : AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  showCheckmark: false,
                                  visualDensity: VisualDensity.compact,
                                  onSelected: (_) => setState(
                                      () => _imageAnalysisMode = 'dish'),
                                ),
                                ChoiceChip(
                                  label: const Text('Từ nguyên liệu',
                                      style: TextStyle(fontSize: 11.5)),
                                  selected: _imageAnalysisMode == 'ingredients',
                                  selectedColor: AppColors.herb,
                                  labelStyle: TextStyle(
                                    color: _imageAnalysisMode == 'ingredients'
                                        ? Colors.white
                                        : AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  showCheckmark: false,
                                  visualDensity: VisualDensity.compact,
                                  onSelected: (_) => setState(
                                      () => _imageAnalysisMode = 'ingredients'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: () =>
                                      _pickImage(ImageSource.gallery),
                                  icon: const Icon(Icons.swap_horiz_rounded,
                                      size: 16),
                                  label: const Text('Đổi ảnh',
                                      style: TextStyle(fontSize: 12)),
                                ),
                                const SizedBox(width: 14),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.terracotta,
                                    padding: EdgeInsets.zero,
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: () =>
                                      setState(() => _imageBytes = null),
                                  icon: const Icon(Icons.close_rounded,
                                      size: 16),
                                  label: const Text('Gỡ ảnh',
                                      style: TextStyle(fontSize: 12)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Prompt Input + Voice STT + World Tabs & Signature Suggestions
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isInfusion
                      ? 'Bạn muốn ngâm loại rượu Đông – Tây nào?'
                      : (isDrink
                          ? 'Bạn muốn pha thức uống gì?'
                          : 'Bạn muốn tạo công thức món nào?'),
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _promptCtrl,
                  minLines: 2,
                  maxLines: 4,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    hintText: _imageBytes != null
                        ? 'Thêm ghi chú nếu cần (vd: ít ngọt, cay nhẹ, cho 4 người)...'
                        : (isInfusion
                            ? 'Ví dụ: Rượu mơ vàng Tây Bắc, Limoncello Ý, hoặc rượu táo mèo...'
                            : (isDrink
                                ? 'Ví dụ: Whiskey Sour mượt bọt, Matcha latte kem mặn...'
                                : 'Ví dụ: Gà Kung Pao Tứ Xuyên, Cá hồi Teriyaki cho 2 người...')),
                    suffixIcon: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: IconButton(
                        tooltip: widget.isRecordingPrompt
                            ? 'Dừng ghi âm'
                            : 'Nói yêu cầu bằng giọng nói',
                        style: IconButton.styleFrom(
                          backgroundColor: widget.isRecordingPrompt
                              ? AppColors.terracotta
                              : AppColors.goldSoft,
                          foregroundColor: widget.isRecordingPrompt
                              ? Colors.white
                              : AppColors.goldDeep,
                        ),
                        onPressed: widget.isTranscribingPrompt
                            ? null
                            : () async {
                                final text = await widget.onToggleVoicePrompt();
                                if (text != null && text.isNotEmpty) {
                                  setState(() {
                                    _promptCtrl.text = text;
                                    _promptCtrl.selection =
                                        TextSelection.fromPosition(
                                      TextPosition(offset: text.length),
                                    );
                                  });
                                }
                              },
                        icon: widget.isTranscribingPrompt
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Icon(
                                widget.isRecordingPrompt
                                    ? Icons.stop_rounded
                                    : Icons.mic_rounded,
                                size: 20,
                              ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  isInfusion
                      ? 'Dòng rượu ngâm Đông – Tây'
                      : (isDrink ? 'Dòng đồ uống thế giới' : 'Nền ẩm thực thế giới'),
                  style: const TextStyle(
                      fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: tabs.map((c) {
                    final selected = c == _selectedCuisine;
                    return ChoiceChip(
                      label: Text(
                        c,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected
                              ? Colors.white
                              : AppColors.textPrimary,
                        ),
                      ),
                      selected: selected,
                      selectedColor: AppColors.espresso,
                      backgroundColor: AppColors.cream,
                      side: BorderSide(
                        color:
                            selected ? AppColors.espresso : AppColors.border,
                      ),
                      showCheckmark: false,
                      onSelected: (_) =>
                          setState(() => _selectedCuisine = c),
                    );
                  }).toList(),
                ),

                // Dynamic Signature Suggestions for the currently selected tab!
                if (suggestions.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceWarm.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.gold.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.star_rounded,
                                size: 16, color: AppColors.goldDeep),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                'Đặc trưng chuẩn tỷ lệ vàng: $_selectedCuisine',
                                style: const TextStyle(
                                  fontSize: 12.2,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.goldDeep,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: suggestions
                              .map(
                                (s) => ActionChip(
                                  backgroundColor: AppColors.surface,
                                  side:
                                      const BorderSide(color: AppColors.border),
                                  visualDensity: VisualDensity.compact,
                                  label: Text(
                                    s,
                                    style: const TextStyle(
                                      fontSize: 11.8,
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _promptCtrl.text = s;
                                      _promptCtrl.selection =
                                          TextSelection.fromPosition(
                                        TextPosition(offset: s.length),
                                      );
                                    });
                                  },
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedStyle,
                        decoration: const InputDecoration(
                          labelText: 'Phong cách',
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                        ),
                        isExpanded: true,
                        items: _cookingStyles
                            .map((s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(s,
                                      style: const TextStyle(fontSize: 13)),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedStyle = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: AppColors.cream,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.remove_rounded, size: 18),
                            onPressed: _servings > 1
                                ? () => setState(() => _servings--)
                                : null,
                          ),
                          Text(
                            '$_servings $_servingUnit',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.add_rounded, size: 18),
                            onPressed: _servings < 20
                                ? () => setState(() => _servings++)
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () =>
                      setState(() => _showTasteTuning = !_showTasteTuning),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        const Icon(Icons.tune_rounded,
                            size: 18, color: AppColors.goldDeep),
                        const SizedBox(width: 6),
                        const Expanded(
                          child: Text(
                            'Tinh chỉnh 6 trục Tỷ lệ vàng vị giác',
                            style: TextStyle(
                              fontSize: 13.2,
                              fontWeight: FontWeight.w700,
                              color: AppColors.goldDeep,
                            ),
                          ),
                        ),
                        if (_isTasteModified)
                          Container(
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.goldSoft,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Đã chỉnh',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.goldDeep,
                              ),
                            ),
                          ),
                        Icon(
                          _showTasteTuning
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                          color: AppColors.goldDeep,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_showTasteTuning) ...[
                  const SizedBox(height: 4),
                  _TasteSlider(
                    label: isInfusion ? 'Ngọt êm' : 'Ngọt',
                    color: AppColors.sweet,
                    value: _targetTaste.sweet,
                    onChanged: (v) => setState(
                        () => _targetTaste = _targetTaste.copyWith(sweet: v)),
                  ),
                  _TasteSlider(
                    label: (isDrink || isInfusion) ? 'Mặn cân vị' : 'Mặn',
                    color: AppColors.salty,
                    value: _targetTaste.salty,
                    onChanged: (v) => setState(
                        () => _targetTaste = _targetTaste.copyWith(salty: v)),
                  ),
                  _TasteSlider(
                    label: isInfusion ? 'Chua dịu' : 'Chua',
                    color: AppColors.sour,
                    value: _targetTaste.sour,
                    onChanged: (v) => setState(
                        () => _targetTaste = _targetTaste.copyWith(sour: v)),
                  ),
                  _TasteSlider(
                    label: isInfusion ? 'Đắng / Chát' : 'Đắng',
                    color: AppColors.bitter,
                    value: _targetTaste.bitter,
                    onChanged: (v) => setState(
                        () => _targetTaste = _targetTaste.copyWith(bitter: v)),
                  ),
                  _TasteSlider(
                    label: (isDrink || isInfusion) ? 'Hậu vị sâu' : 'Umami',
                    color: AppColors.umami,
                    value: _targetTaste.umami,
                    onChanged: (v) => setState(
                        () => _targetTaste = _targetTaste.copyWith(umami: v)),
                  ),
                  _TasteSlider(
                    label: isInfusion
                        ? 'Hương / Độ rượu'
                        : (isDrink ? 'Hương / Nồng độ' : 'Cay / Thơm / Béo'),
                    color: AppColors.aroma,
                    value: _targetTaste.aroma,
                    onChanged: (v) => setState(
                        () => _targetTaste = _targetTaste.copyWith(aroma: v)),
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      key: const Key('reset-taste-default-button'),
                      style: TextButton.styleFrom(
                        foregroundColor: _isTasteModified
                            ? AppColors.goldDeep
                            : AppColors.textMuted,
                        backgroundColor: _isTasteModified
                            ? AppColors.goldSoft
                            : AppColors.surfaceWarm,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                      ),
                      onPressed: _resetTasteToDefault,
                      icon: const Icon(Icons.restart_alt_rounded, size: 17),
                      label: const Text(
                        'Trở về tỷ lệ mặc định',
                        style: TextStyle(
                            fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: widget.isGenerating ? null : _handleGenerate,
                    icon: widget.isGenerating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: AppColors.goldBright,
                            ),
                          )
                        : Icon(
                            _imageBytes != null
                                ? Icons.document_scanner_rounded
                                : Icons.auto_awesome_rounded,
                            size: 20,
                          ),
                    label: Text(
                      widget.isGenerating
                          ? 'Đang phân tích & cân chỉnh tỷ lệ vàng...'
                          : (_imageBytes != null
                              ? 'Phân tích ảnh & Tạo công thức'
                              : 'Tạo công thức chuẩn Tỷ lệ vàng'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Sample Golden Ratio gallery filtered to active category
        Row(
          children: [
            const Icon(Icons.menu_book_rounded,
                size: 19, color: AppColors.goldDeep),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                isInfusion
                    ? 'Mẫu rượu ngâm Đông – Tây chuẩn (xem ngay)'
                    : (isDrink
                        ? 'Mẫu thức uống tỷ lệ vàng (xem ngay)'
                        : 'Mẫu món ăn tỷ lệ vàng (xem ngay)'),
                style:
                    const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...samplesToShow.map((r) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => widget.onOpenRecipe(r),
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: r.isInfusion
                                ? const Color(0xFFF4E4E2)
                                : (r.isDrink
                                    ? AppColors.herbSoft
                                    : AppColors.goldSoft),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            r.isInfusion
                                ? Icons.wine_bar_rounded
                                : (r.isDrink
                                    ? Icons.local_bar_rounded
                                    : Icons.restaurant_rounded),
                            color: r.isInfusion
                                ? AppColors.terracotta
                                : (r.isDrink
                                    ? AppColors.herb
                                    : AppColors.goldDeep),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r.title,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                r.goldenRatioFormula,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.2,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.goldDeep,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${r.cuisine} · Hài hòa ${r.harmonyScore}/100',
                                style: const TextStyle(
                                  fontSize: 11.8,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded,
                            color: AppColors.textMuted),
                      ],
                    ),
                  ),
                ),
              ),
            )),
      ],
    );
  }
}

class _ModeTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ModeTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFBE7B5) : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? AppColors.espresso : Colors.white70,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: selected ? AppColors.espresso : Colors.white70,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TasteSlider extends StatelessWidget {
  final String label;
  final Color color;
  final double value;
  final ValueChanged<double> onChanged;

  const _TasteSlider({
    required this.label,
    required this.color,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 108,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: color,
              thumbColor: color,
              inactiveTrackColor: AppColors.surfaceWarm,
              trackHeight: 4,
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            ),
            child: Slider(
              min: 0,
              max: 100,
              value: value,
              onChanged: onChanged,
            ),
          ),
        ),
        SizedBox(
          width: 32,
          child: Text(
            '${value.round()}',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
