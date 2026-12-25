import 'dart:async';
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
  final Set<int> _checkedPrep = {};
  final Set<int> _completedSteps = {};
  late bool _saved;
  UnitDisplayMode _unitMode = UnitDisplayMode.both;

  // Built-in step countdown timer
  Timer? _timer;
  int? _activeTimerStep;
  int _remainingSeconds = 0;

  @override
  void initState() {
    super.initState();
    _servings = widget.recipe.servings;
    _saved = widget.isSaved;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  double get _scale =>
      widget.recipe.servings > 0 ? _servings / widget.recipe.servings : 1.0;

  void _toggleStepTimer(int stepOrder, int durationSeconds) {
    if (_activeTimerStep == stepOrder) {
      _timer?.cancel();
      setState(() {
        _activeTimerStep = null;
        _remainingSeconds = 0;
      });
      return;
    }

    _timer?.cancel();
    setState(() {
      _activeTimerStep = stepOrder;
      _remainingSeconds = durationSeconds;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        t.cancel();
        setState(() {
          _activeTimerStep = null;
          _remainingSeconds = 0;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.herb,
            content: Text('⏰ Đã hết giờ bước $stepOrder! Kiểm tra món ngay nhé.'),
          ),
        );
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  String _formatCountdown(int sec) {
    final m = sec ~/ 60;
    final s = sec % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.recipe;
    final totalMinutes = r.prepMinutes + r.cookMinutes;
    final typeTitle = r.isInfusion
        ? 'Công thức ngâm rượu Đông – Tây'
        : (r.isDrink ? 'Công thức thức uống' : 'Công thức món ăn');

    return Scaffold(
      appBar: AppBar(
        title: Text(typeTitle),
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
                const SnackBar(
                    content: Text('Đã sao chép công thức chuẩn tỷ lệ vàng')),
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
                      icon: r.isInfusion
                          ? Icons.wine_bar_rounded
                          : (r.isDrink
                              ? Icons.local_bar_rounded
                              : Icons.restaurant_rounded),
                      label: r.cuisine,
                    ),
                    _HeroPill(
                      icon: Icons.schedule_rounded,
                      label: r.isInfusion
                          ? 'Sơ chế ${r.prepMinutes} phút'
                          : '$totalMinutes phút',
                    ),
                    _HeroPill(
                      icon: Icons.school_rounded,
                      label: r.difficulty,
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
                          Icon(Icons.balance_rounded,
                              color: AppColors.goldBright, size: 17),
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
                          fontSize: 16.5,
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
                    backgroundColor: widget.isSpeaking
                        ? AppColors.terracotta
                        : AppColors.gold,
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
                    widget.isSpeaking
                        ? Icons.stop_rounded
                        : Icons.volume_up_rounded,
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
              label: const Text('Thực hành cùng Live Bếp Trưởng (Rảnh tay)'),
            ),
          ),
          const SizedBox(height: 16),

          // Dedicated Infusion Guide for Ngâm rượu Đông - Tây
          if (r.infusionGuide != null) ...[
            _InfusionGuideCard(guide: r.infusionGuide!),
            const SizedBox(height: 16),
          ],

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
                    (r.isDrink || r.isInfusion)
                        ? 'Cân đối ngọt – chua – đắng – mặn nhẹ – hậu vị & hương'
                        : 'Cân đối ngũ vị + hương thơm / béo / cay',
                    style: const TextStyle(
                        fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: TasteRadarChart(
                      profile: r.tasteProfile,
                      isDrink: r.isDrink || r.isInfusion,
                      size: 215,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Equipment & Prep Checklist (Mise en place for beginners)
          if (r.equipment.isNotEmpty || r.prepChecklist.isNotEmpty) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.checklist_rounded,
                            size: 20, color: AppColors.herb),
                        SizedBox(width: 7),
                        Text(
                          'Dụng cụ & Sơ chế trước khi làm',
                          style: TextStyle(
                              fontSize: 15.5, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    if (r.equipment.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: r.equipment
                            .map((eq) => Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceWarm,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '• $eq',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
                    ],
                    if (r.prepChecklist.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ...List.generate(r.prepChecklist.length, (i) {
                        final checked = _checkedPrep.contains(i);
                        return InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => setState(() {
                            if (checked) {
                              _checkedPrep.remove(i);
                            } else {
                              _checkedPrep.add(i);
                            }
                          }),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  checked
                                      ? Icons.check_box_rounded
                                      : Icons.check_box_outline_blank_rounded,
                                  size: 19,
                                  color: checked
                                      ? AppColors.herb
                                      : AppColors.textMuted,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    r.prepChecklist[i],
                                    style: TextStyle(
                                      fontSize: 13,
                                      height: 1.38,
                                      decoration: checked
                                          ? TextDecoration.lineThrough
                                          : null,
                                      color: checked
                                          ? AppColors.textMuted
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Ingredients with live scaler AND unit converter toggle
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
                          'Nguyên liệu & gia vị đầy đủ',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800),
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
                              '$_servings ${r.servingUnit}',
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
                  const SizedBox(height: 10),
                  // Unit mode switch (Both / g-ml / Muỗng-Chén-Ly)
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _UnitChip(
                        label: 'Cả hai (g/ml + muỗng)',
                        selected: _unitMode == UnitDisplayMode.both,
                        onTap: () =>
                            setState(() => _unitMode = UnitDisplayMode.both),
                      ),
                      _UnitChip(
                        label: 'g / ml',
                        selected: _unitMode == UnitDisplayMode.metric,
                        onTap: () =>
                            setState(() => _unitMode = UnitDisplayMode.metric),
                      ),
                      _UnitChip(
                        label: 'Muỗng / Chén / Ly',
                        selected: _unitMode == UnitDisplayMode.household,
                        onTap: () => setState(
                            () => _unitMode = UnitDisplayMode.household),
                      ),
                    ],
                  ),
                  if (_servings != r.servings)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Đã tự động quy đổi từ ${r.servings} → $_servings ${r.servingUnit} (giữ nguyên tỷ lệ vàng)',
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
                        padding: const EdgeInsets.symmetric(
                            vertical: 8, horizontal: 2),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              checked
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 20,
                              color: checked
                                  ? AppColors.herb
                                  : AppColors.textMuted,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    ing.name,
                                    style: TextStyle(
                                      fontSize: 13.8,
                                      fontWeight: FontWeight.w600,
                                      decoration: checked
                                          ? TextDecoration.lineThrough
                                          : null,
                                      color: checked
                                          ? AppColors.textMuted
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                  if (ing.role.isNotEmpty ||
                                      (ing.note?.isNotEmpty ?? false))
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Wrap(
                                        spacing: 6,
                                        children: [
                                          if (ing.role.isNotEmpty)
                                            Text(
                                              ing.role,
                                              style: const TextStyle(
                                                fontSize: 11.4,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.goldDeep,
                                              ),
                                            ),
                                          if (ing.note?.isNotEmpty ?? false)
                                            Text(
                                              '· ${ing.note}',
                                              style: const TextStyle(
                                                fontSize: 11.4,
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
                              constraints: const BoxConstraints(maxWidth: 136),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 5),
                              decoration: BoxDecoration(
                                color: AppColors.goldSoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    _unitMode == UnitDisplayMode.household
                                        ? ing.formatHouseholdAmount(_scale)
                                        : ing.formatAmount(_scale),
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontSize: 12.6,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.goldDeep,
                                    ),
                                  ),
                                  if (_unitMode == UnitDisplayMode.both)
                                    Text(
                                      ing.formatHouseholdAmount(_scale),
                                      textAlign: TextAlign.right,
                                      style: const TextStyle(
                                        fontSize: 10.6,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                ],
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

          // Detailed Beginner-Proof Steps
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Quy trình chi tiết từng bước',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ),
                Text(
                  '${_completedSteps.length}/${r.steps.length} hoàn thành',
                  style: const TextStyle(
                    fontSize: 12.2,
                    fontWeight: FontWeight.w700,
                    color: AppColors.herb,
                  ),
                ),
              ],
            ),
          ),
          ...r.steps.map((step) {
            final done = _completedSteps.contains(step.order);
            final isTimerRunning = _activeTimerStep == step.order;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: done
                        ? AppColors.herb.withValues(alpha: 0.5)
                        : AppColors.border,
                    width: done ? 1.5 : 1,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: () => setState(() {
                              if (done) {
                                _completedSteps.remove(step.order);
                              } else {
                                _completedSteps.add(step.order);
                              }
                            }),
                            child: Container(
                              width: 32,
                              height: 32,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: done
                                    ? AppColors.herb
                                    : AppColors.espresso,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: done
                                  ? const Icon(Icons.check_rounded,
                                      size: 18, color: Colors.white)
                                  : Text(
                                      '${step.order}',
                                      style: const TextStyle(
                                        color: AppColors.goldBright,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                      ),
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
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    decoration: done
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: done
                                        ? AppColors.textMuted
                                        : AppColors.textPrimary,
                                  ),
                                ),
                                if ((step.timeLabel?.isNotEmpty ?? false) ||
                                    (step.temperatureOrHeat?.isNotEmpty ??
                                        false)) ...[
                                  const SizedBox(height: 5),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      if (step.timeLabel?.isNotEmpty ?? false)
                                        _StepMetaBadge(
                                          icon: Icons.timer_outlined,
                                          text: step.timeLabel!,
                                          color: AppColors.goldDeep,
                                        ),
                                      if (step.temperatureOrHeat?.isNotEmpty ??
                                          false)
                                        _StepMetaBadge(
                                          icon: Icons
                                              .local_fire_department_outlined,
                                          text: step.temperatureOrHeat!,
                                          color: AppColors.terracotta,
                                        ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Nghe hướng dẫn bước này',
                            icon: const Icon(Icons.volume_up_rounded,
                                size: 20, color: AppColors.goldDeep),
                            onPressed: () =>
                                widget.onSpeak(step.toSpeechText()),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        step.instruction,
                        style: const TextStyle(
                          fontSize: 13.8,
                          height: 1.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (step.durationSeconds != null &&
                          step.durationSeconds! > 0) ...[
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            minimumSize: Size.zero,
                            foregroundColor: isTimerRunning
                                ? AppColors.terracotta
                                : AppColors.espresso,
                            backgroundColor: isTimerRunning
                                ? AppColors.terracotta.withValues(alpha: 0.08)
                                : AppColors.surfaceWarm,
                            side: BorderSide(
                              color: isTimerRunning
                                  ? AppColors.terracotta
                                  : AppColors.border,
                            ),
                          ),
                          onPressed: () => _toggleStepTimer(
                              step.order, step.durationSeconds!),
                          icon: Icon(
                            isTimerRunning
                                ? Icons.stop_rounded
                                : Icons.play_arrow_rounded,
                            size: 17,
                          ),
                          label: Text(
                            isTimerRunning
                                ? 'Đang đếm: ${_formatCountdown(_remainingSeconds)}'
                                : 'Bấm giờ ${_formatCountdown(step.durationSeconds!)}',
                            style: const TextStyle(
                                fontSize: 12.2, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                      if (step.visualCue != null &&
                          step.visualCue!.trim().isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _StepCallout(
                          icon: Icons.visibility_rounded,
                          label: 'Dấu hiệu đạt chuẩn',
                          text: step.visualCue!,
                          color: AppColors.herb,
                          bg: AppColors.herbSoft.withValues(alpha: 0.6),
                        ),
                      ],
                      if (step.commonMistake != null &&
                          step.commonMistake!.trim().isNotEmpty) ...[
                        const SizedBox(height: 7),
                        _StepCallout(
                          icon: Icons.warning_amber_rounded,
                          label: 'Tránh lỗi hay gặp',
                          text: step.commonMistake!,
                          color: AppColors.terracotta,
                          bg: AppColors.terracotta.withValues(alpha: 0.08),
                        ),
                      ],
                      if (step.tip != null && step.tip!.trim().isNotEmpty) ...[
                        const SizedBox(height: 7),
                        _StepCallout(
                          icon: Icons.tips_and_updates_rounded,
                          label: 'Mẹo nhỏ',
                          text: step.tip!,
                          color: AppColors.goldDeep,
                          bg: AppColors.surfaceWarm,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }),

          if (r.qualityCheck != null && r.qualityCheck!.trim().isNotEmpty) ...[
            _BulletSectionCard(
              title: 'Kiểm tra chất lượng trước khi phục vụ',
              icon: Icons.verified_rounded,
              accent: AppColors.espresso,
              bg: AppColors.surfaceWarm,
              items: [r.qualityCheck!],
            ),
            const SizedBox(height: 12),
          ],

          if (r.chefTips.isNotEmpty) ...[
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
                          style: const TextStyle(
                              fontSize: 12.5, fontWeight: FontWeight.w600),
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

class _InfusionGuideCard extends StatelessWidget {
  final InfusionGuide guide;

  const _InfusionGuideCard({required this.guide});

  @override
  Widget build(BuildContext context) {
    Widget row(IconData icon, String label, String val) {
      if (val.trim().isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 17, color: AppColors.terracotta),
            const SizedBox(width: 8),
            Expanded(
              child: RichText(
                text: TextSpan(
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: AppColors.textPrimary,
                  ),
                  children: [
                    TextSpan(
                      text: '$label: ',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    TextSpan(text: val),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFBF3F1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.terracotta.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.wine_bar_rounded,
                  size: 20, color: AppColors.terracotta),
              SizedBox(width: 7),
              Text(
                'Thông số ngâm ủ rượu Đông – Tây',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.terracotta,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          row(Icons.liquor_rounded, 'Rượu nền & độ cồn', guide.baseSpirit),
          row(Icons.balance_rounded, 'Tỷ lệ ngâm chuẩn', guide.infusionRatio),
          row(Icons.calendar_month_rounded, 'Thời gian ủ', guide.agingDuration),
          row(Icons.thermostat_rounded, 'Bảo quản', guide.storageTemp),
          row(Icons.clean_hands_rounded, 'Tiệt trùng bình', guide.vesselPrep),
          row(Icons.filter_alt_rounded, 'Lọc bã & chiết chai',
              guide.filteringStep),
          row(Icons.health_and_safety_rounded, 'Lưu ý an toàn',
              guide.safetyNote),
        ],
      ),
    );
  }
}

class _UnitChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _UnitChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? Colors.white : AppColors.textPrimary,
        ),
      ),
      selected: selected,
      selectedColor: AppColors.espresso,
      backgroundColor: AppColors.cream,
      side: BorderSide(
          color: selected ? AppColors.espresso : AppColors.border),
      visualDensity: VisualDensity.compact,
      showCheckmark: false,
      onSelected: (_) => onTap(),
    );
  }
}

class _StepMetaBadge extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _StepMetaBadge({
    required this.icon,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 11.2,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepCallout extends StatelessWidget {
  final IconData icon;
  final String label;
  final String text;
  final Color color;
  final Color bg;

  const _StepCallout({
    required this.icon,
    required this.label,
    required this.text,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15.5, color: color),
          const SizedBox(width: 7),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 12.2,
                  height: 1.4,
                  color: AppColors.textPrimary,
                ),
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: TextStyle(fontWeight: FontWeight.w800, color: color),
                  ),
                  TextSpan(text: text),
                ],
              ),
            ),
          ),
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
          Icon(icon,
              size: 14, color: highlight ? AppColors.goldBright : Colors.white70),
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
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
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
                    Text('• ',
                        style: TextStyle(
                            color: accent, fontWeight: FontWeight.w800)),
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
