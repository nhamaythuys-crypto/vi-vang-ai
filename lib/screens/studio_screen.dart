import 'package:material_ui/material_ui.dart';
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
    required bool isDrink,
    required String cuisineOrStyle,
    required String cookingStyle,
    required int servings,
    required TasteProfile targetTaste,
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
  bool _isDrink = false;
  int _servings = 2;
  String _selectedCuisine = 'Việt Nam';
  String _selectedStyle = 'Chuẩn vị gốc';
  bool _showTasteTuning = false;
  TasteProfile _targetTaste = TasteProfile.balancedFood;

  static const _foodCuisines = [
    'Việt Nam',
    'Nhật Bản',
    'Hàn Quốc',
    'Thái Lan',
    'Trung Hoa',
    'Ý (Italia)',
    'Pháp',
    'Mexico',
    'Ấn Độ',
    'Trung Đông',
    'Tây Ban Nha',
    'Sáng tạo Quốc tế',
  ];

  static const _drinkStyles = [
    'Cocktail cổ điển',
    'Mocktail tươi mát',
    'Cà phê đặc sản',
    'Trà sữa / Trà trái cây',
    'Nước ép / Smoothie',
    'Trà truyền thống thế giới',
    'Signature Bar',
    'Đồ uống lên men / Detox',
  ];

  static const _cookingStyles = [
    'Chuẩn vị gốc',
    'Tối giản tại nhà',
    'Fine dining / Signature',
    'Ít đường / Healthy',
  ];

  static const _foodSuggestions = [
    'Bò lúc lắc sốt tiêu đen mật ong',
    'Mì Ramen Shoyu nước trong béo vừa',
    'Pad Thai tôm chuẩn vị chua cay ngọt mặn',
    'Bò bít tết sốt bơ tỏi thảo mộc Pháp',
    'Sốt pesto húng quế & mì Ý tươi',
  ];

  static const _drinkSuggestions = [
    'Matcha latte kem mặn cân bằng vị đắng ngọt',
    'Mojito chanh vàng bạc hà tươi ít đường',
    'Negroni biến tấu cam máu dễ uống',
    'Trà đào cam sả ủ lạnh chuẩn quán specialty',
    'Espresso Tonic bưởi hồng sảng khoái',
  ];

  @override
  void dispose() {
    _promptCtrl.dispose();
    super.dispose();
  }

  void _switchCategory(bool drink) {
    setState(() {
      _isDrink = drink;
      _selectedCuisine = drink ? _drinkStyles.first : _foodCuisines.first;
      _targetTaste = drink ? TasteProfile.balancedDrink : TasteProfile.balancedFood;
      _servings = drink ? 1 : 2;
    });
  }

  Future<void> _handleGenerate() async {
    final prompt = _promptCtrl.text.trim();
    if (prompt.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isDrink
                ? 'Hãy nhập hoặc nói tên thức uống / nguyên liệu bạn muốn pha nhé.'
                : 'Hãy nhập hoặc nói tên món ăn / nguyên liệu bạn muốn nấu nhé.',
          ),
        ),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    await widget.onGenerate(
      prompt: prompt,
      isDrink: _isDrink,
      cuisineOrStyle: _selectedCuisine,
      cookingStyle: _selectedStyle,
      servings: _servings,
      targetTaste: _targetTaste,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cuisines = _isDrink ? _drinkStyles : _foodCuisines;
    final suggestions = _isDrink ? _drinkSuggestions : _foodSuggestions;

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
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
                          'TỶ LỆ VÀNG VỊ GIÁC',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                            color: AppColors.goldBright,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (!widget.settings.hasApiKey)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFFBE7B5),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: widget.onOpenSettings,
                      icon: const Icon(Icons.key_rounded, size: 15),
                      label: const Text('Gắn API key', style: TextStyle(fontSize: 12)),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Sáng tạo mọi món ăn & thức uống trên thế giới',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.24,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Định lượng chuẩn g/ml cân bằng Ngọt · Mặn · Chua · Đắng · Umami · Hương thơm.',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.78),
                  height: 1.38,
                ),
              ),
              const SizedBox(height: 16),
              // Food / Drink Segmented Switch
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
                        selected: !_isDrink,
                        onTap: () => _switchCategory(false),
                      ),
                    ),
                    Expanded(
                      child: _ModeTab(
                        label: 'Thức uống',
                        icon: Icons.local_bar_rounded,
                        selected: _isDrink,
                        onTap: () => _switchCategory(true),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Prompt Input + Voice STT
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isDrink
                      ? 'Bạn muốn pha thức uống gì?'
                      : 'Bạn muốn tạo công thức món nào?',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _promptCtrl,
                  minLines: 2,
                  maxLines: 4,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    hintText: _isDrink
                        ? 'Ví dụ: Cocktail chanh leo với gin, ít ngọt, thơm thảo mộc...'
                        : 'Ví dụ: Cá hồi áp chảo sốt bơ chanh kiểu Nhật cho 2 người...',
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
                                    _promptCtrl.selection = TextSelection.fromPosition(
                                      TextPosition(offset: text.length),
                                    );
                                  });
                                }
                              },
                        icon: widget.isTranscribingPrompt
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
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
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: suggestions
                        .map((s) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ActionChip(
                                backgroundColor: AppColors.surfaceWarm,
                                side: BorderSide.none,
                                label: Text(
                                  s,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                onPressed: () => setState(() => _promptCtrl.text = s),
                              ),
                            ))
                        .toList(),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  _isDrink ? 'Dòng đồ uống' : 'Nền ẩm thực thế giới',
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: cuisines.map((c) {
                    final selected = c == _selectedCuisine;
                    return ChoiceChip(
                      label: Text(
                        c,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                      selected: selected,
                      selectedColor: AppColors.espresso,
                      backgroundColor: AppColors.cream,
                      side: BorderSide(
                        color: selected ? AppColors.espresso : AppColors.border,
                      ),
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _selectedCuisine = c),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedStyle,
                        decoration: const InputDecoration(
                          labelText: 'Phong cách',
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        isExpanded: true,
                        items: _cookingStyles
                            .map((s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(s, style: const TextStyle(fontSize: 13)),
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
                            '$_servings ${_isDrink ? 'ly' : 'phần'}',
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
                  onTap: () => setState(() => _showTasteTuning = !_showTasteTuning),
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
                    label: 'Ngọt',
                    color: AppColors.sweet,
                    value: _targetTaste.sweet,
                    onChanged: (v) =>
                        setState(() => _targetTaste = _targetTaste.copyWith(sweet: v)),
                  ),
                  _TasteSlider(
                    label: _isDrink ? 'Mặn cân vị' : 'Mặn',
                    color: AppColors.salty,
                    value: _targetTaste.salty,
                    onChanged: (v) =>
                        setState(() => _targetTaste = _targetTaste.copyWith(salty: v)),
                  ),
                  _TasteSlider(
                    label: 'Chua',
                    color: AppColors.sour,
                    value: _targetTaste.sour,
                    onChanged: (v) =>
                        setState(() => _targetTaste = _targetTaste.copyWith(sour: v)),
                  ),
                  _TasteSlider(
                    label: 'Đắng',
                    color: AppColors.bitter,
                    value: _targetTaste.bitter,
                    onChanged: (v) =>
                        setState(() => _targetTaste = _targetTaste.copyWith(bitter: v)),
                  ),
                  _TasteSlider(
                    label: _isDrink ? 'Hậu vị sâu' : 'Umami',
                    color: AppColors.umami,
                    value: _targetTaste.umami,
                    onChanged: (v) =>
                        setState(() => _targetTaste = _targetTaste.copyWith(umami: v)),
                  ),
                  _TasteSlider(
                    label: _isDrink ? 'Hương / Nồng độ' : 'Cay / Thơm / Béo',
                    color: AppColors.aroma,
                    value: _targetTaste.aroma,
                    onChanged: (v) =>
                        setState(() => _targetTaste = _targetTaste.copyWith(aroma: v)),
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
                        : const Icon(Icons.auto_awesome_rounded, size: 20),
                    label: Text(
                      widget.isGenerating
                          ? 'Đang cân chỉnh tỷ lệ vàng...'
                          : 'Tạo công thức chuẩn Tỷ lệ vàng',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Sample Golden Ratio gallery (works offline!)
        const Row(
          children: [
            Icon(Icons.menu_book_rounded, size: 19, color: AppColors.goldDeep),
            SizedBox(width: 7),
            Text(
              'Bộ tỷ lệ vàng kinh điển (xem ngay)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...widget.sampleRecipes.map((r) => Padding(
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
                            color: r.isDrink ? AppColors.herbSoft : AppColors.goldSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            r.isDrink
                                ? Icons.local_bar_rounded
                                : Icons.restaurant_rounded,
                            color: r.isDrink ? AppColors.herb : AppColors.goldDeep,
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
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFBE7B5) : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: selected ? AppColors.espresso : Colors.white70,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: selected ? AppColors.espresso : Colors.white70,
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
          width: 105,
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
