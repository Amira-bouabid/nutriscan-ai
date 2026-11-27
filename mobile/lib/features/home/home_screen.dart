import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/calorie_ring.dart';
import '../../core/widgets/macro_bar.dart';

String greeting(DateTime now) {
  final h = now.hour;
  if (h < 11) return 'Bon matin';
  if (h < 18) return 'Bon après-midi';
  return 'Bonsoir';
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(summaryProvider);
    final name = ref.watch(profileProvider).valueOrNull?.name ?? '';
    final tt = Theme.of(context).textTheme;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async => ref.refresh(summaryProvider.future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Text('${greeting(DateTime.now())}${name.isEmpty ? '' : ', $name'}', style: tt.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
            Text("Voici où tu en es aujourd'hui.", style: tt.bodyLarge),
            const SizedBox(height: 24),
            summary.when(
              loading: () => const SizedBox(height: 300, child: Center(child: CircularProgressIndicator())),
              error: (e, _) => _ErrorCard(onRetry: () => ref.invalidate(summaryProvider)),
              data: (s) => _Body(s: s),
            ),
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  final DaySummary s;
  const _Body({required this.s});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(child: CalorieRing(totals: s.totals, targets: s.targets)),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              MacroBar(label: 'Protéines', value: s.totals.protein, target: s.targets.proteinG.toDouble(), color: AppColors.protein),
              MacroBar(label: 'Glucides', value: s.totals.carbs, target: s.targets.carbsG.toDouble(), color: AppColors.carbs),
              MacroBar(label: 'Lipides', value: s.totals.fat, target: s.targets.fatG.toDouble(), color: AppColors.fat),
              MacroBar(label: 'Fibres', value: s.totals.fiber, target: s.targets.fiberG.toDouble(), color: AppColors.fiber),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        if (s.remainingProteinG > 0 && s.meals.isNotEmpty)
          Card(
            color: AppColors.peach.withValues(alpha: 0.22),
            child: ListTile(
              contentPadding: const EdgeInsets.all(18),
              leading: const Icon(Icons.lightbulb_outline),
              title: Text('Il te reste ${s.remainingProteinG.round()} g de protéines', style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
              subtitle: const Text('Poisson, œufs, légumineuses ou yaourt nature feraient l\'affaire.'),
            ),
          ),
        const SizedBox(height: 24),
        Text("Repas d'aujourd'hui", style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        if (s.meals.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                const Icon(Icons.restaurant_menu, size: 36),
                const SizedBox(height: 10),
                const Text('Aucun repas enregistré.'),
                const SizedBox(height: 16),
                FilledButton(onPressed: () => context.go('/scan'), child: const Text('Scanner mon repas')),
              ]),
            ),
          )
        else
          ...s.meals.map((m) => Padding(padding: const EdgeInsets.only(bottom: 10), child: MealTile(meal: m))),
      ],
    );
  }
}

class MealTile extends StatelessWidget {
  final Meal meal;
  const MealTile({super.key, required this.meal});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        title: Text(meal.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
        subtitle: Text('${_label(meal.mealType)} · P ${meal.protein.round()} · G ${meal.carbs.round()} · L ${meal.fat.round()}'),
        trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${meal.kcal.round()}', style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          Text('kcal', style: tt.labelSmall),
        ]),
      ),
    );
  }

  static String _label(String t) =>
      {'breakfast': 'Petit-déj', 'lunch': 'Déjeuner', 'dinner': 'Dîner', 'snack': 'Collation'}[t] ?? t;
}

class _ErrorCard extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorCard({required this.onRetry});
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            const Text('Impossible de joindre le serveur.'),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Réessayer')),
          ]),
        ),
      );
}
