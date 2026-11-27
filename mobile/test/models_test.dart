import 'package:flutter_test/flutter_test.dart';
import 'package:nutriscan_ai/core/models/models.dart';

void main() {
  test('ScanResult parse', () {
    final r = ScanResult.fromJson({
      'id': 'abc',
      'status': 'done',
      'items': [
        {'id': 1, 'detected_name': 'riz', 'food_name': 'riz basmati cuit', 'grams': 150, 'confidence': 0.8, 'cooking': '',
         'kcal': 195, 'protein': 4, 'carbs': 42, 'fat': 0.5, 'fiber': 0.6, 'needs_confirmation': false, 'user_corrected': false}
      ],
      'totals': {'kcal': 195, 'protein': 4, 'carbs': 42, 'fat': 0.5, 'fiber': 0.6},
      'quality_score': 70,
      'quality_label': 'Bon équilibre',
      'kcal_margin_pct': 16,
    });
    expect(r.isDone, true);
    expect(r.items.first.label, 'riz basmati cuit');
    expect(r.totals.kcal, 195);
  });
}
