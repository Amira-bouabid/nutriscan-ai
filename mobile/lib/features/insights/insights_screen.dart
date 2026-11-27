import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/models/models.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    final weekly = ref.watch(weeklyProvider);
    final profile = ref.watch(profileProvider).valueOrNull;
    return SafeArea(
      child: weekly.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(child: TextButton(onPressed: () => ref.invalidate(weeklyProvider), child: const Text('Réessayer'))),
        data: (w) => ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 24), children: [
          Text('Insights', style: tt.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(w.headline, style: tt.titleMedium?.copyWith(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w800)),
          const SizedBox(height: 20),
          _ChartCard(
            sentence: 'Moyenne : ${w.averages.kcal.round()} kcal/jour, ${w.adherencePct} % de jours dans ta cible.',
            child: _KcalChart(w: w, target: profile?.targets.kcal.toDouble()),
          ),
          const SizedBox(height: 16),
          _ChartCard(
            sentence: 'Protéines : ${w.averages.protein.round()} g/jour en moyenne.',
            child: _ProteinChart(w: w, target: profile?.targets.proteinG.toDouble()),
          ),
          const SizedBox(height: 24),
          if (w.insights.isNotEmpty) Text('Ce que je remarque', style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ...w.insights.map((s) => Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text('• $s', style: tt.bodyLarge))),
          const SizedBox(height: 20),
          if (w.suggestions.isNotEmpty) ...[
            Text('Pour la semaine prochaine', style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            ...w.suggestions.map((s) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(color: AppColors.peach.withValues(alpha: 0.2), child: Padding(padding: const EdgeInsets.all(18), child: Text(s))),
                )),
          ],
        ]),
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final String sentence;
  final Widget child;
  const _ChartCard({required this.sentence, required this.child});
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(sentence, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 18),
            SizedBox(height: 170, child: child),
          ]),
        ),
      );
}

String _dayLabel(List<Map<String, dynamic>> days, double i) {
  final idx = i.toInt();
  if (idx < 0 || idx >= days.length) return '';
  return DateFormat('E', 'fr').format(DateTime.parse(days[idx]['date'])).substring(0, 1).toUpperCase();
}

FlTitlesData _titles(List<Map<String, dynamic>> days) => FlTitlesData(
      leftTitles: const AxisTitles(),
      topTitles: const AxisTitles(),
      rightTitles: const AxisTitles(),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(showTitles: true, reservedSize: 24, getTitlesWidget: (v, _) => Text(_dayLabel(days, v))),
      ),
    );

class _KcalChart extends StatelessWidget {
  final Weekly w;
  final double? target;
  const _KcalChart({required this.w, this.target});
  @override
  Widget build(BuildContext context) {
    final spots = [for (var i = 0; i < w.days.length; i++) FlSpot(i.toDouble(), (w.days[i]['kcal'] as num).toDouble())];
    return LineChart(LineChartData(
      gridData: const FlGridData(show: false),
      borderData: FlBorderData(show: false),
      titlesData: _titles(w.days),
      minY: 0,
      extraLinesData: ExtraLinesData(horizontalLines: [
        if (target != null) HorizontalLine(y: target!, color: AppColors.peach, strokeWidth: 2, dashArray: [6, 5]),
      ]),
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          color: Theme.of(context).colorScheme.primary,
          barWidth: 4,
          dotData: const FlDotData(show: true),
          belowBarData: BarAreaData(show: true, color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12)),
        ),
      ],
    ));
  }
}

class _ProteinChart extends StatelessWidget {
  final Weekly w;
  final double? target;
  const _ProteinChart({required this.w, this.target});
  @override
  Widget build(BuildContext context) {
    return BarChart(BarChartData(
      gridData: const FlGridData(show: false),
      borderData: FlBorderData(show: false),
      titlesData: _titles(w.days),
      extraLinesData: ExtraLinesData(horizontalLines: [
        if (target != null) HorizontalLine(y: target!, color: AppColors.peach, strokeWidth: 2, dashArray: [6, 5]),
      ]),
      barGroups: [
        for (var i = 0; i < w.days.length; i++)
          BarChartGroupData(x: i, barRods: [
            BarChartRodData(
              toY: (w.days[i]['protein'] as num).toDouble(),
              width: 16,
              color: AppColors.protein,
              borderRadius: BorderRadius.circular(6),
            ),
          ]),
      ],
    ));
  }
}
