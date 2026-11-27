import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/models/models.dart';
import '../../core/network/api_client.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    final history = ref.watch(historyProvider);
    return SafeArea(
      child: history.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(child: TextButton(onPressed: () => ref.invalidate(historyProvider), child: const Text('Réessayer'))),
        data: (meals) {
          if (meals.isEmpty) return const Center(child: Text('Ton historique apparaîtra ici.'));
          final byDay = <String, List<Meal>>{};
          for (final m in meals) {
            byDay.putIfAbsent(DateFormat('yyyy-MM-dd').format(m.eatenAt), () => []).add(m);
          }
          final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(historyProvider.future),
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 24), children: [
              Text('Historique', style: tt.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 20),
              ...days.map((d) => _DaySection(date: DateTime.parse(d), meals: byDay[d]!)),
            ]),
          );
        },
      ),
    );
  }
}

/// Frise verticale : un point par jour relié par une ligne, avec miniatures des repas.
class _DaySection extends ConsumerWidget {
  final DateTime date;
  final List<Meal> meals;
  const _DaySection({required this.date, required this.meals});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    final kcal = meals.fold<double>(0, (a, m) => a + m.kcal).round();
    final token = ref.read(tokenStoreProvider).access;
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 28,
          child: Column(children: [
            Container(width: 14, height: 14, decoration: const BoxDecoration(color: AppColors.peach, shape: BoxShape.circle)),
            Expanded(child: Container(width: 2, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.12))),
          ]),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(DateFormat('EEEE d MMM', 'fr').format(date), style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                Text('$kcal kcal', style: tt.labelLarge),
              ]),
              const SizedBox(height: 10),
              ...meals.map((m) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: SizedBox(
                              width: 56,
                              height: 56,
                              child: m.hasImage && m.scanId != null
                                  ? Image.network('$apiUrl/scans/${m.scanId}/image',
                                      headers: {'Authorization': 'Bearer $token'}, fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => const _Placeholder())
                                  : const _Placeholder(),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                              Text('${DateFormat.Hm().format(m.eatenAt)} · ${m.kcal.round()} kcal · qualité ${m.qualityScore}', style: tt.bodySmall),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                  )),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();
  @override
  Widget build(BuildContext context) => Container(color: AppColors.mint.withValues(alpha: 0.5), child: const Icon(Icons.restaurant, color: AppColors.sage));
}
