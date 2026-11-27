import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/app_colors.dart';

/// Anneau calorique : arc principal + trois fins arcs de macros (protéines, glucides, lipides).
class CalorieRing extends StatelessWidget {
  final Totals totals;
  final Targets targets;
  const CalorieRing({super.key, required this.totals, required this.targets});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) {
        final left = (targets.kcal - totals.kcal).round();
        return SizedBox(
          width: 260,
          height: 260,
          child: CustomPaint(
            painter: _RingPainter(
              kcal: (totals.kcal / targets.kcal).clamp(0, 1) * t,
              protein: (totals.protein / targets.proteinG).clamp(0, 1) * t,
              carbs: (totals.carbs / targets.carbsG).clamp(0, 1) * t,
              fat: (totals.fat / targets.fatG).clamp(0, 1) * t,
              track: cs.onSurface.withValues(alpha: 0.08),
              main: cs.primary,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${(totals.kcal * t).round()}',
                      style: Theme.of(context).textTheme.displayMedium?.copyWith(fontWeight: FontWeight.w800, height: 1)),
                  Text('/ ${targets.kcal} kcal', style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 6),
                  Text(left >= 0 ? '$left restantes' : '${-left} au-dessus',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.peach, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  final double kcal, protein, carbs, fat;
  final Color track, main;
  _RingPainter({required this.kcal, required this.protein, required this.carbs, required this.fat, required this.track, required this.main});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 30;

    Paint stroke(Color color, double w) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;

    // Arc principal
    canvas.drawCircle(c, r, stroke(track, 16));
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), -math.pi / 2, 2 * math.pi * kcal, false, stroke(main, 16));

    // Trois secteurs de macros sur l'anneau extérieur, séparés par des respirations
    final outer = Rect.fromCircle(center: c, radius: r + 20);
    const gap = 0.18;
    const sector = (2 * math.pi - 3 * gap) / 3;
    final macros = [(protein, AppColors.protein), (carbs, AppColors.carbs), (fat, AppColors.fat)];
    for (var i = 0; i < 3; i++) {
      final start = -math.pi / 2 + gap / 2 + i * (sector + gap);
      canvas.drawArc(outer, start, sector, false, stroke(track, 5));
      canvas.drawArc(outer, start, sector * macros[i].$1, false, stroke(macros[i].$2, 5));
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter o) =>
      o.kcal != kcal || o.protein != protein || o.carbs != carbs || o.fat != fat || o.main != main;
}
