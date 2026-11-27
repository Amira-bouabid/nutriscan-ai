import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/models.dart';
import '../../core/providers.dart';

Future<void> showEditItemSheet(BuildContext context, WidgetRef ref, String scanId, ScanItem item) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    builder: (_) => _EditSheet(scanId: scanId, item: item),
  );
}

class _EditSheet extends ConsumerStatefulWidget {
  final String scanId;
  final ScanItem item;
  const _EditSheet({required this.scanId, required this.item});
  @override
  ConsumerState<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends ConsumerState<_EditSheet> {
  late double _grams = widget.item.grams.clamp(10, 800).toDouble();
  String? _food;
  List<String> _suggestions = [];
  bool _busy = false;

  Future<void> _search(String q) async {
    final res = await ref.read(apiProvider).searchFoods(q);
    if (mounted) setState(() => _suggestions = res);
  }

  Future<void> _apply() async {
    setState(() => _busy = true);
    try {
      await ref.read(scanProvider(widget.scanId).notifier).correct(
            widget.item.id,
            grams: _grams.roundToDouble() == widget.item.grams ? null : _grams.roundToDouble(),
            foodName: _food,
          );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.item.label, style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 18),
        Text('Portion : ${_grams.round()} g', style: tt.titleSmall),
        Slider(value: _grams, min: 10, max: 800, divisions: 79, onChanged: (v) => setState(() => _grams = v)),
        const SizedBox(height: 8),
        TextField(
          decoration: const InputDecoration(hintText: 'Changer d\'aliment (ex : saumon, quinoa…)', prefixIcon: Icon(Icons.search)),
          onChanged: _search,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: _suggestions
              .take(8)
              .map((s) => ChoiceChip(label: Text(s), selected: _food == s, onSelected: (_) => setState(() => _food = s)))
              .toList(),
        ),
        const SizedBox(height: 20),
        FilledButton(onPressed: _busy ? null : _apply, child: const Text('Appliquer')),
      ]),
    );
  }
}
