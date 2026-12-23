import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/recipe.dart';
import '../theme.dart';
import 'taste_radar_chart.dart';

class RecipeDetailScreen extends StatefulWidget {
  final Recipe recipe;
  final bool isSaved;
  final VoidCallback onToggleSave;
  final Future<void> Function(String text) onSpeak;
  final VoidCallback onStopSpeech;
  final bool isSpeaking;
  final void Function(Recipe recipe) onAskChef;
  final void Function(Recipe recipe) onOpenLive;

  const RecipeDetailScreen({
    super.key,
    required this.recipe,
    required this.isSaved,
    required this.onToggleSave,
    required this.onSpeak,
    required this.onStopSpeech,
    required this.isSpeaking,
    required this.onAskChef,
    required this.onOpenLive,
  });

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  late int _servings;
  final Set<int> _checkedIngredients = {};
  late bool _saved;

  @override
  void initState() {
    super.initState();
    _servings = widget.recipe.servings;
    _saved = widget.isSaved;
  }

  double get _scale =>
      widget.recipe.servings > 0 ? _servings / widget.recipe.servings : 1.0;

  @override
  Widget build(BuildContext context) {
    final r = widget.recipe;
    final totalMinutes = r.prepMinutes + r.cookMinutes;

    return Scaffold(
      appBar: AppBar(
        title: Text(r.isDrink ? 'Công thức thức uống' : 'Công thức món ăn'),
        actions: [
          IconButton(
            tooltip: _saved ? 'Đã lưu' : 'Lưu vào sổ tay',
            icon: Icon(
              _saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              color: _saved ? AppColors.gold : AppColors.textPrimary,
            ),
            onPressed: () {
              widget.onToggleSave();
              setState(() => _saved = !_saved);
            },
          ),
          IconButton(
            tooltip: 'Sao chép công thức',
            icon: const Icon(Icons.copy_rounded),
            onPressed: () {
              Clipboard.setData(
                ClipboardData(text: r.toReadableText(targetServings: _servings)),
              );
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Đã sao chép công thức chuẩn tỷ lệ vàng')),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          // Hero Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.espresso, AppColors.espressoSoft],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _HeroPill(
                      icon: r.isDrink ? Icons.local_bar_rounded : Icons.restaurant_rounded,
                      label: r.cuisine,
                    ),
                    _HeroPill(
                      icon: Icons.schedule_rounded,
                      label: '$totalMinutes phút',
                    ),
                    _HeroPill(
                      icon: Icons.auto_awesome_rounded,
                      label: 'Hài hòa ${r.harmonyScore}/100',
                      highlight: true,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  r.title,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
                if (r.subtitle.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    r.subtitle,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: Colors.white.withValues(alpha: 0.78),
                      height: 1.4,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.goldBright.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.balance_rounded, color: AppColors.goldBright, size: 17),
                          SizedBox(width: 6),
                          Text(
                            'TỶ LỆ VÀNG CỦA VỊ GIÁC',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                              color: AppColors.goldBright,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        r.goldenRatioFormula,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFFBE7B5),
                        ),
                      ),
                      if (r.goldenRatioExplanation.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          r.goldenRatioExplanation,
                          style: TextStyle(
                            fontSize: 12.8,
                            height: 1.45,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Quick voice & AI actions
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: widget.isSpeaking ? AppColors.terracotta : AppColors.gold,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () {
                    if (widget.isSpeaking) {
                      widget.onStopSpeech();
                    } else {
                      widget.onSpeak(r.toSpeechSummary());
                    }
                  },
                  icon: Icon(
                    widget.isSpeaking ? Icons.stop_rounded : Icons.volume_up_rounded,
                    size: 19,
                  ),
                  label: Text(widget.isSpeaking ? 'Dừng đọc' : 'Nghe công thức'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => widget.onAskChef(r),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                  label: const Text('Hỏi Bếp Trưởng'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.herb,
                side: BorderSide(color: AppColors.herb.withValues(alpha: 0.45)),
                backgroundColor: AppColors.herbSoft.withValues(alpha: 0.45),
              ),
              onPressed: () => widget.onOpenLive(r),
              icon: const Icon(Icons.graphic_eq_rounded, size: 19),
              label: const Text('Nấu cùng Live Bếp Trưởng (Rảnh tay)'),
            ),
          ),
          const SizedBox(height: 16),

          // Taste Radar Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Bản đồ cân bằng vị giác',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    r.isDrink
                        ? 'Cân đối ngọt – chua – đắng – mặn nhẹ – hậu vị & hương'
                        : 'Cân đối ngũ vị + hương thơm / béo / cay',
                    style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: TasteRadarChart(
                      profile: r.tasteProfile,
                      isDrink: r.isDrink,
                      size: 215,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Ingredients with live scaler
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Nguyên liệu định lượng',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.surfaceWarm,
                          borderRadius: BorderRadius.circular(12),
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
                              '$_servings ${r.isDrink ? 'ly' : 'phần'}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.add_rounded, size: 18),
                              onPressed: _servings < 30
                                  ? () => setState(() => _servings++)
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (_servings != r.servings)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'Đã tự động quy đổi từ ${r.servings} → $_servings ${r.isDrink ? 'ly' : 'phần'} (giữ nguyên tỷ lệ vàng)',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.herb,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  ...List.generate(r.ingredients.length, (i) {
                    final ing = r.ingredients[i];
                    final checked = _checkedIngredients.contains(i);
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        setState(() {
                          if (checked) {
                            _checkedIngredients.remove(i);
                          } else {
                            _checkedIngredients.add(i);
                          }
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              checked
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 20,
                              color: checked ? AppColors.herb : AppColors.textMuted,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    ing.name,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      decoration: checked
                                          ? TextDecoration.lineThrough
                                          : null,
                                      color: checked
                                          ? AppColors.textMuted
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                  if (ing.role.isNotEmpty || (ing.note?.isNotEmpty ?? false))
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Wrap(
                                        spacing: 6,
                                        children: [
                                          if (ing.role.isNotEmpty)
                                            Text(
                                              ing.role,
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.goldDeep,
                                              ),
                                            ),
                                          if (ing.note?.isNotEmpty ?? false)
                                            Text(
                                              '· ${ing.note}',
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: AppColors.goldSoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                ing.formatAmount(_scale),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.goldDeep,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Steps
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              'Quy trình thực hiện',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ),
          ...r.steps.map((step) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.espresso,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${step.order}',
                            style: const TextStyle(
                              color: AppColors.goldBright,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                step.title,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                step.instruction,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  height: 1.48,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              if (step.tip != null && step.tip!.trim().isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceWarm,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(Icons.tips_and_updates_rounded,
                                          size: 16, color: AppColors.goldDeep),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          step.tip!,
                                          style: const TextStyle(
                                            fontSize: 12.2,
                                            height: 1.4,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )),

          if (r.chefTips.isNotEmpty) ...[
            const SizedBox(height: 6),
            _BulletSectionCard(
              title: 'Mẹo đầu bếp & biến tấu',
              icon: Icons.star_rounded,
              accent: AppColors.goldDeep,
              bg: AppColors.goldSoft.withValues(alpha: 0.55),
              items: r.chefTips,
            ),
          ],
          if (r.balanceFixes.isNotEmpty) ...[
            const SizedBox(height: 12),
            _BulletSectionCard(
              title: 'Cứu món nếu lỡ lệch vị',
              icon: Icons.healing_rounded,
              accent: AppColors.herb,
              bg: AppColors.herbSoft.withValues(alpha: 0.65),
              items: r.balanceFixes,
            ),
          ],
          if (r.pairings.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'Gợi ý kết hợp hoàn hảo',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: r.pairings
                  .map((p) => Chip(
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.border),
                        label: Text(
                          p,
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool highlight;

  const _HeroPill({
    required this.icon,
    required this.label,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: highlight
            ? AppColors.goldBright.withValues(alpha: 0.2)
            : Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: highlight
              ? AppColors.goldBright.withValues(alpha: 0.6)
              : Colors.white.withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: highlight ? AppColors.goldBright : Colors.white70),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.8,
              fontWeight: FontWeight.w600,
              color: highlight ? AppColors.goldBright : Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _BulletSectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accent;
  final Color bg;
  final List<String> items;

  const _BulletSectionCard({
    required this.title,
    required this.icon,
    required this.accent,
    required this.bg,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...items.map((text) => Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('• ', style: TextStyle(color: accent, fontWeight: FontWeight.w800)),
                    Expanded(
                      child: Text(
                        text,
                        style: const TextStyle(fontSize: 13.2, height: 1.42),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}
