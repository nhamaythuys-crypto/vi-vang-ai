import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/recipe.dart';
import '../theme.dart';

class TasteRadarChart extends StatelessWidget {
  final TasteProfile profile;
  final bool isDrink;
  final double size;

  const TasteRadarChart({
    super.key,
    required this.profile,
    this.isDrink = false,
    this.size = 220,
  });

  @override
  Widget build(BuildContext context) {
    final labels = isDrink
        ? const ['Ngọt', 'Chua', 'Đắng', 'Mặn nhẹ', 'Hậu vị', 'Hương']
        : const ['Ngọt', 'Mặn', 'Chua', 'Đắng', 'Umami', 'Cay/Thơm'];
    final values = isDrink
        ? [
            profile.sweet,
            profile.sour,
            profile.bitter,
            profile.salty,
            profile.umami,
            profile.aroma,
          ]
        : [
            profile.sweet,
            profile.salty,
            profile.sour,
            profile.bitter,
            profile.umami,
            profile.aroma,
          ];
    final colors = isDrink
        ? const [
            AppColors.sweet,
            AppColors.sour,
            AppColors.bitter,
            AppColors.salty,
            AppColors.umami,
            AppColors.aroma,
          ]
        : const [
            AppColors.sweet,
            AppColors.salty,
            AppColors.sour,
            AppColors.bitter,
            AppColors.umami,
            AppColors.aroma,
          ];

    return Column(
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _RadarPainter(
              values: values,
              labels: labels,
              dotColors: colors,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: List.generate(6, (i) {
            return SizedBox(
              width: 100,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        labels[i],
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        '${values[i].round()}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: colors[i],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: (values[i] / 100).clamp(0.0, 1.0),
                      minHeight: 5,
                      backgroundColor: AppColors.surfaceWarm,
                      valueColor: AlwaysStoppedAnimation<Color>(colors[i]),
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _RadarPainter extends CustomPainter {
  final List<double> values;
  final List<String> labels;
  final List<Color> dotColors;

  _RadarPainter({
    required this.values,
    required this.labels,
    required this.dotColors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.34;
    const sides = 6;

    final gridPaint = Paint()
      ..color = AppColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // Draw concentric hexagons
    for (final level in [0.25, 0.5, 0.75, 1.0]) {
      final path = Path();
      for (int i = 0; i < sides; i++) {
        final angle = -math.pi / 2 + (2 * math.pi * i) / sides;
        final p = Offset(
          center.dx + math.cos(angle) * radius * level,
          center.dy + math.sin(angle) * radius * level,
        );
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    // Golden ratio inner sweet-spot ring (0.618)
    final goldenPaint = Paint()
      ..color = AppColors.gold.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(center, radius * 0.618, goldenPaint);

    // Axes & labels
    for (int i = 0; i < sides; i++) {
      final angle = -math.pi / 2 + (2 * math.pi * i) / sides;
      final edge = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      canvas.drawLine(center, edge, gridPaint);

      final labelOffset = Offset(
        center.dx + math.cos(angle) * (radius + 23),
        center.dy + math.sin(angle) * (radius + 20),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(labelOffset.dx - tp.width / 2, labelOffset.dy - tp.height / 2));
    }

    // Value polygon
    final poly = Path();
    final pts = <Offset>[];
    for (int i = 0; i < sides; i++) {
      final angle = -math.pi / 2 + (2 * math.pi * i) / sides;
      final v = (values[i] / 100).clamp(0.08, 1.0);
      final p = Offset(
        center.dx + math.cos(angle) * radius * v,
        center.dy + math.sin(angle) * radius * v,
      );
      pts.add(p);
      if (i == 0) {
        poly.moveTo(p.dx, p.dy);
      } else {
        poly.lineTo(p.dx, p.dy);
      }
    }
    poly.close();

    final fillPaint = Paint()
      ..color = AppColors.gold.withValues(alpha: 0.24)
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = AppColors.goldDeep
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(poly, fillPaint);
    canvas.drawPath(poly, strokePaint);

    // Dots
    for (int i = 0; i < sides; i++) {
      canvas.drawCircle(pts[i], 4.5, Paint()..color = Colors.white);
      canvas.drawCircle(pts[i], 3.2, Paint()..color = dotColors[i]);
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) {
    return oldDelegate.values != values || oldDelegate.labels != labels;
  }
}
