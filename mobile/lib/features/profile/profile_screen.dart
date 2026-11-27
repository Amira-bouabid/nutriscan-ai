import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app.dart';
import '../../core/models/models.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';

const _goals = {'lose': 'Perdre', 'maintain': 'Maintenir', 'gain': 'Prendre'};
const _activities = {'sedentary': 'Sédentaire', 'light': 'Léger', 'moderate': 'Modéré', 'active': 'Actif', 'very_active': 'Très actif'};
const _allergens = ['gluten', 'lait', 'œuf', 'poisson', 'crustacés', 'fruits à coque', 'soja'];

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Profile? _p;
  Targets? _targets;
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final saved = await ref.read(apiProvider).saveProfile(_p!);
      setState(() {
        _p = saved;
        _targets = saved.targets;
      });
      ref.invalidate(summaryProvider);
      ref.invalidate(weeklyProvider);
      ref.invalidate(profileProvider);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Objectifs mis à jour')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(profileProvider);
    final tt = Theme.of(context).textTheme;
    return SafeArea(
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(child: TextButton(onPressed: () => ref.invalidate(profileProvider), child: const Text('Réessayer'))),
        data: (loaded) {
          _p ??= loaded;
          _targets ??= loaded.targets;
          final p = _p!;
          final t = _targets!;
          return ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 32), children: [
            Text('Profil', style: tt.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            Card(
              color: AppColors.sage,
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Ton objectif quotidien', style: tt.labelLarge?.copyWith(color: AppColors.mint)),
                  const SizedBox(height: 6),
                  Text('${t.kcal} kcal', style: tt.displaySmall?.copyWith(color: AppColors.cream, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text('P ${t.proteinG} g · G ${t.carbsG} g · L ${t.fatG} g · Fibres ${t.fiberG} g', style: const TextStyle(color: AppColors.cream)),
                  const SizedBox(height: 4),
                  Text('Métabolisme de base ${t.bmr} kcal (Mifflin-St Jeor)', style: tt.bodySmall?.copyWith(color: AppColors.mint)),
                ]),
              ),
            ),
            const SizedBox(height: 24),
            _section('Objectif'),
            Wrap(spacing: 8, children: _goals.entries.map((e) => ChoiceChip(label: Text(e.value), selected: p.goal == e.key, onSelected: (_) => setState(() => _p = p.copyWith(goal: e.key)))).toList()),
            _section('Activité'),
            Wrap(spacing: 8, runSpacing: 8, children: _activities.entries.map((e) => ChoiceChip(label: Text(e.value), selected: p.activity == e.key, onSelected: (_) => setState(() => _p = p.copyWith(activity: e.key)))).toList()),
            _section('Morphologie'),
            Row(children: [
              ChoiceChip(label: const Text('Femme'), selected: p.sex == 'female', onSelected: (_) => setState(() => _p = p.copyWith(sex: 'female'))),
              const SizedBox(width: 8),
              ChoiceChip(label: const Text('Homme'), selected: p.sex == 'male', onSelected: (_) => setState(() => _p = p.copyWith(sex: 'male'))),
            ]),
            _slider('Âge', p.age.toDouble(), 14, 90, ' ans', (v) => setState(() => _p = p.copyWith(age: v.round()))),
            _slider('Taille', p.heightCm, 130, 220, ' cm', (v) => setState(() => _p = p.copyWith(heightCm: v.roundToDouble()))),
            _slider('Poids', p.weightKg, 35, 200, ' kg', (v) => setState(() => _p = p.copyWith(weightKg: v.roundToDouble()))),
            _section('Allergies'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _allergens.map((a) {
                final on = p.allergies.contains(a);
                return FilterChip(
                  label: Text(a),
                  selected: on,
                  onSelected: (v) => setState(() => _p = p.copyWith(allergies: v ? [...p.allergies, a] : p.allergies.where((x) => x != a).toList())),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _saving ? null : _save, child: const Text('Enregistrer')),
            const SizedBox(height: 24),
            _section('Apparence'),
            SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('Auto')),
                ButtonSegment(value: ThemeMode.light, label: Text('Clair')),
                ButtonSegment(value: ThemeMode.dark, label: Text('Sombre')),
              ],
              selected: {ref.watch(themeModeProvider)},
              onSelectionChanged: (s) => ref.read(themeModeProvider.notifier).state = s.first,
            ),
            const SizedBox(height: 16),
            TextButton(onPressed: () => signOut(ref), child: const Center(child: Text('Se déconnecter'))),
          ]);
        },
      ),
    );
  }

  Widget _section(String t) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Text(t, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)));

  Widget _slider(String label, double v, double min, double max, String unit, ValueChanged<double> on) => Row(children: [
        SizedBox(width: 64, child: Text(label)),
        Expanded(child: Slider(value: v.clamp(min, max), min: min, max: max, onChanged: on)),
        SizedBox(width: 64, child: Text('${v.round()}$unit', textAlign: TextAlign.end)),
      ]);
}
