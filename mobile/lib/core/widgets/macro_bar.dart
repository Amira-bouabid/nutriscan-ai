import 'package:flutter/material.dart';

class MacroBar extends StatelessWidget {
  final String label;
  final double value, target;
  final Color color;
  const MacroBar({super.key, required this.label, required this.value, required this.target, required this.color});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: tt.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
              Text('${value.round()} / ${target.round()} g', style: tt.labelMedium),
            ],
          ),
          const SizedBox(height: 6),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: target == 0 ? 0 : (value / target).clamp(0, 1)),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: v,
                minHeight: 8,
                color: color,
                backgroundColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.08),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
