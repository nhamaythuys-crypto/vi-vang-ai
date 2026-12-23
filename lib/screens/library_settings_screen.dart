import 'package:material_ui/material_ui.dart';
import '../models/recipe.dart';
import '../theme.dart';

class LibrarySettingsScreen extends StatefulWidget {
  final AppSettings settings;
  final List<Recipe> savedRecipes;
  final List<Recipe> sampleRecipes;
  final Future<void> Function(AppSettings updated) onSaveSettings;
  final Future<String> Function(String key, String model) onVerifyKey;
  final void Function(Recipe recipe) onOpenRecipe;
  final void Function(String recipeId) onDeleteSaved;

  const LibrarySettingsScreen({
    super.key,
    required this.settings,
    required this.savedRecipes,
    required this.sampleRecipes,
    required this.onSaveSettings,
    required this.onVerifyKey,
    required this.onOpenRecipe,
    required this.onDeleteSaved,
  });

  @override
  State<LibrarySettingsScreen> createState() => _LibrarySettingsScreenState();
}

class _LibrarySettingsScreenState extends State<LibrarySettingsScreen> {
  late TextEditingController _apiKeyCtrl;
  late String _textModel;
  late String _ttsModel;
  late String _voiceName;
  bool _obscureKey = true;
  bool _testing = false;
  String? _testMessage;
  bool _testOk = false;
  String _filter = 'all'; // all | food | drink

  static const _textModels = [
    ('gemini-4-hydrogen', 'Gemini 4 Hydrogen (Khuyên dùng · nhanh & cân bằng)'),
    ('gemini-4-neon', 'Gemini 4 Neon (Sáng tạo & phân tích vị sâu)'),
    ('gemini-4-carbon', 'Gemini 4 Carbon (Mạnh nhất)'),
    ('gemini-3.5-flash-lite', 'Gemini 3.5 Flash-Lite (Rất nhanh & tiết kiệm)'),
    ('gemini-3.1-flash-lite', 'Gemini 3.1 Flash-Lite (Siêu nhẹ)'),
  ];

  static const _ttsModels = [
    ('gemini-3.8-flash-lite-tts', 'Gemini 3.8 Flash-Lite TTS (Nhanh)'),
    ('gemini-3.8-flash-tts', 'Gemini 3.8 Flash TTS (Biểu cảm cao)'),
  ];

  static const _voices = [
    'Kore',
    'Aoede',
    'Puck',
    'Charon',
    'Fenrir',
    'Zephyr',
    'Leda',
    'Orus',
  ];

  @override
  void initState() {
    super.initState();
    _apiKeyCtrl = TextEditingController(text: widget.settings.apiKey);
    _textModel = widget.settings.textModel;
    _ttsModel = widget.settings.ttsModel;
    _voiceName = widget.settings.voiceName;
  }

  @override
  void didUpdateWidget(covariant LibrarySettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settings.apiKey != widget.settings.apiKey &&
        _apiKeyCtrl.text != widget.settings.apiKey) {
      _apiKeyCtrl.text = widget.settings.apiKey;
    }
  }

  @override
  void dispose() {
    _apiKeyCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveSettings() async {
    final updated = AppSettings(
      apiKey: _apiKeyCtrl.text.trim(),
      textModel: _textModel,
      ttsModel: _ttsModel,
      voiceName: _voiceName,
    );
    await widget.onSaveSettings(updated);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã lưu cài đặt Gemini API trên máy')),
    );
  }

  Future<void> _verifyKey() async {
    final key = _apiKeyCtrl.text.trim();
    if (key.isEmpty) {
      setState(() {
        _testOk = false;
        _testMessage = 'Hãy dán Gemini API key trước khi kiểm tra.';
      });
      return;
    }
    setState(() {
      _testing = true;
      _testMessage = null;
    });
    try {
      final msg = await widget.onVerifyKey(key, _textModel);
      await _saveSettings();
      if (!mounted) return;
      setState(() {
        _testOk = true;
        _testMessage = msg;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _testOk = false;
        _testMessage = e.toString();
      });
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final combined = [
      ...widget.savedRecipes,
      ...widget.sampleRecipes.where(
        (s) => !widget.savedRecipes.any((r) => r.id == s.id),
      ),
    ].where((r) {
      if (_filter == 'food') return !r.isDrink;
      if (_filter == 'drink') return r.isDrink;
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        // Gemini API Settings Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.goldSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.key_rounded,
                          color: AppColors.goldDeep, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Cấu hình Gemini API',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            widget.settings.hasApiKey
                                ? 'Đã lưu key cục bộ trên máy'
                                : 'Chưa gắn API key (dùng thử mẫu offline)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: widget.settings.hasApiKey
                                  ? AppColors.herb
                                  : AppColors.goldDeep,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _apiKeyCtrl,
                  obscureText: _obscureKey,
                  decoration: InputDecoration(
                    labelText: 'Gemini API Key',
                    hintText: 'AIza...',
                    suffixIcon: IconButton(
                      icon: Icon(_obscureKey
                          ? Icons.visibility_rounded
                          : Icons.visibility_off_rounded),
                      onPressed: () => setState(() => _obscureKey = !_obscureKey),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Lấy key tại aistudio.google.com/apikey. Key chỉ lưu trên thiết bị cá nhân này, không gửi tới máy chủ trung gian nào.',
                  style: TextStyle(fontSize: 11.8, color: AppColors.textSecondary, height: 1.38),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _textModel,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Model tạo công thức & chat',
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  items: _textModels
                      .map((m) => DropdownMenuItem(
                            value: m.$1,
                            child: Text(m.$2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13)),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _textModel = v);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<String>(
                        initialValue: _ttsModel,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Model giọng đọc (TTS)',
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        items: _ttsModels
                            .map((m) => DropdownMenuItem(
                                  value: m.$1,
                                  child: Text(m.$2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12.5)),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _ttsModel = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        initialValue: _voiceName,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Giọng đọc',
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        items: _voices
                            .map((v) => DropdownMenuItem(
                                  value: v,
                                  child: Text(v, style: const TextStyle(fontSize: 13)),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _voiceName = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_testMessage != null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _testOk
                          ? AppColors.herbSoft
                          : AppColors.terracotta.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _testMessage!,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _testOk ? AppColors.herb : AppColors.terracotta,
                      ),
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: _saveSettings,
                        child: const Text('Lưu cài đặt'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: _testing ? null : _verifyKey,
                      icon: _testing
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.verified_rounded, size: 17),
                      label: const Text('Kiểm tra'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),

        // Saved Recipes Library
        Row(
          children: [
            const Expanded(
              child: Text(
                'Sổ tay công thức',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ),
            Text(
              '${combined.length} công thức',
              style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Tất cả'),
              selected: _filter == 'all',
              selectedColor: AppColors.espresso,
              labelStyle: TextStyle(
                color: _filter == 'all' ? Colors.white : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              showCheckmark: false,
              onSelected: (_) => setState(() => _filter = 'all'),
            ),
            ChoiceChip(
              label: const Text('Món ăn'),
              selected: _filter == 'food',
              selectedColor: AppColors.espresso,
              labelStyle: TextStyle(
                color: _filter == 'food' ? Colors.white : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              showCheckmark: false,
              onSelected: (_) => setState(() => _filter = 'food'),
            ),
            ChoiceChip(
              label: const Text('Thức uống'),
              selected: _filter == 'drink',
              selectedColor: AppColors.espresso,
              labelStyle: TextStyle(
                color: _filter == 'drink' ? Colors.white : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              showCheckmark: false,
              onSelected: (_) => setState(() => _filter = 'drink'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...combined.map((r) {
          final isUserSaved = widget.savedRecipes.any((x) => x.id == r.id);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                leading: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: r.isDrink ? AppColors.herbSoft : AppColors.goldSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    r.isDrink ? Icons.local_bar_rounded : Icons.restaurant_rounded,
                    color: r.isDrink ? AppColors.herb : AppColors.goldDeep,
                    size: 22,
                  ),
                ),
                title: Text(
                  r.title,
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.goldenRatioFormula,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.goldDeep,
                      ),
                    ),
                    Text(
                      '${r.cuisine} · ${isUserSaved ? 'Đã lưu' : 'Mẫu chuẩn'}',
                      style: const TextStyle(
                          fontSize: 11.5, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                trailing: isUserSaved
                    ? IconButton(
                        icon: const Icon(Icons.delete_outline_rounded,
                            color: AppColors.textMuted),
                        onPressed: () => widget.onDeleteSaved(r.id),
                      )
                    : const Icon(Icons.chevron_right_rounded,
                        color: AppColors.textMuted),
                onTap: () => widget.onOpenRecipe(r),
              ),
            ),
          );
        }),
      ],
    );
  }
}
