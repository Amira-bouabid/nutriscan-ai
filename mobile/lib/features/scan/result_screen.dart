import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import 'edit_item_sheet.dart';

class ResultScreen extends ConsumerStatefulWidget {
  final String scanId;
  final String? imagePath;
  const ResultScreen({super.key, required this.scanId, this.imagePath});
  @override
  ConsumerState<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends ConsumerState<ResultScreen> {
  String _mealType = 'lunch';
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(apiProvider).saveMeal(widget.scanId, _mealType);
      HapticFeedback.mediumImpact();
      ref.invalidate(summaryProvider);
      ref.invalidate(historyProvider);
      ref.invalidate(weeklyProvider);
      if (mounted) context.go('/home');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Impossible de sauvegarder (déjà ajouté ?)')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(scanProvider(widget.scanId));
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverAppBar(
          expandedHeight: 260,
          pinned: true,
          leading: const BackButton(),
          flexibleSpace: FlexibleSpaceBar(
            background: Hero(
              tag: 'scan-image',
              child: widget.imagePath != null
                  ? Image.file(File(widget.imagePath!), fit: BoxFit.cover)
                  : Container(color: AppColors.forest),
            ),
          ),
        ),
        state.when(
          loading: () => const SliverFillRemaining(child: _Analyzing()),
          error: (e, _) => const SliverFillRemaining(child: Center(child: Text('Erreur de chargement.'))),
          data: (r) {
            if (r.isFailed) {
              return SliverFillRemaining(
                  child: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text("L'analyse a échoué : ${r.error ?? 'inconnu'}"))));
            }
            if (!r.isDone) return const SliverFillRemaining(child: _Analyzing());
            return SliverPadding(
              padding: const EdgeInsets.all(20),
              sliver: SliverList.list(children: [
                _LabelCard(r: r),
                if (r.allergenWarnings.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: Colors.red.withValues(alpha: 0.12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('⚠ Allergènes détectés', style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                        ...r.allergenWarnings.map((w) => Text('• $w')),
                      ]),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Text('Aliments identifiés', style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('Touche un aliment pour corriger le nom ou la portion.', style: tt.bodySmall),
                const SizedBox(height: 12),
                ...r.items.map((i) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ItemCard(
                        item: i,
                        onTap: () => showEditItemSheet(context, ref, widget.scanId, i),
                      ),
                    )),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  children: {'breakfast': 'Petit-déj', 'lunch': 'Déjeuner', 'dinner': 'Dîner', 'snack': 'Collation'}
                      .entries
                      .map((e) => ChoiceChip(label: Text(e.value), selected: _mealType == e.key, onSelected: (_) => setState(() => _mealType = e.key)))
                      .toList(),
                ),
                const SizedBox(height: 16),
                FilledButton(onPressed: _saving ? null : _save, child: const Text('Ajouter au journal')),
                const SizedBox(height: 8),
                Text('Estimation indicative, pas un avis médical.', textAlign: TextAlign.center, style: tt.bodySmall),
              ]),
            );
          },
        ),
      ]),
    );
  }
}

class _Analyzing extends StatelessWidget {
  const _Analyzing();
  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CircularProgressIndicator(color: AppColors.peach),
          const SizedBox(height: 18),
          Text('Analyse de ton assiette…', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          const Text('Identification, portions, valeurs nutritionnelles'),
        ]),
      );
}

/// Carte "étiquette" du repas : calories, marge d'incertitude, score qualité, macros.
class _LabelCard extends StatelessWidget {
  final ScanResult r;
  const _LabelCard({required this.r});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final t = r.totals;
    Widget macro(String l, double v, Color c) => Expanded(
          child: Column(children: [
            Text('${v.round()} g', style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Container(height: 4, width: 28, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 4),
            Text(l, style: tt.labelSmall),
          ]),
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${t.kcal.round()}', style: tt.displayMedium?.copyWith(fontWeight: FontWeight.w800, height: 1)),
            const SizedBox(width: 6),
            Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('kcal  ±${r.kcalMarginPct} %', style: tt.titleSmall)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: AppColors.peach.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(16)),
              child: Column(children: [
                Text('${r.qualityScore}', style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                Text('/100', style: tt.labelSmall),
              ]),
            ),
          ]),
          const SizedBox(height: 6),
          Text(r.qualityLabel, style: tt.bodyMedium?.copyWith(color: cs.primary, fontWeight: FontWeight.w700)),
          const Divider(height: 28),
          Row(children: [
            macro('Protéines', t.protein, AppColors.protein),
            macro('Glucides', t.carbs, AppColors.carbs),
            macro('Lipides', t.fat, AppColors.fat),
            macro('Fibres', t.fiber, AppColors.fiber),
          ]),
        ]),
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  final ScanItem item;
  final VoidCallback onTap;
  const _ItemCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(item.label, style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800))),
              Text('${item.grams.round()} g · ${item.kcal.round()} kcal', style: tt.labelLarge),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: item.confidence,
                    minHeight: 6,
                    color: item.confidence >= 0.6 ? AppColors.sage : AppColors.peach,
                    backgroundColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.08),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text('${(item.confidence * 100).round()} %', style: tt.labelSmall),
            ]),
            if (item.needsConfirmation && !item.userCorrected)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text('Est-ce bien « ${item.detectedName} » ? Touche pour confirmer.',
                    style: tt.labelMedium?.copyWith(color: AppColors.peach, fontWeight: FontWeight.w800)),
              ),
            if (item.userCorrected) Padding(padding: const EdgeInsets.only(top: 8), child: Text('✓ Corrigé par toi', style: tt.labelSmall)),
          ]),
        ),
      ),
    );
  }
}
