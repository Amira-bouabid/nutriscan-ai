double _d(dynamic v) => (v as num?)?.toDouble() ?? 0;

class Totals {
  final double kcal, protein, carbs, fat, fiber;
  const Totals({this.kcal = 0, this.protein = 0, this.carbs = 0, this.fat = 0, this.fiber = 0});
  factory Totals.fromJson(Map<String, dynamic> j) => Totals(
      kcal: _d(j['kcal']), protein: _d(j['protein']), carbs: _d(j['carbs']), fat: _d(j['fat']), fiber: _d(j['fiber']));
}

class Targets {
  final int bmr, tdee, kcal, proteinG, carbsG, fatG, fiberG;
  const Targets({this.bmr = 0, this.tdee = 0, this.kcal = 2000, this.proteinG = 100, this.carbsG = 250, this.fatG = 60, this.fiberG = 28});
  factory Targets.fromJson(Map<String, dynamic> j) => Targets(
      bmr: j['bmr'], tdee: j['tdee'], kcal: j['kcal'], proteinG: j['protein_g'], carbsG: j['carbs_g'], fatG: j['fat_g'], fiberG: j['fiber_g']);
}

class Profile {
  final String name, sex, activity, goal, diet;
  final int age;
  final double heightCm, weightKg;
  final List<String> allergies;
  final Targets targets;
  const Profile({required this.name, required this.sex, required this.age, required this.heightCm, required this.weightKg,
      required this.activity, required this.goal, required this.diet, required this.allergies, required this.targets});

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
      name: j['name'] ?? '', sex: j['sex'], age: j['age'], heightCm: _d(j['height_cm']), weightKg: _d(j['weight_kg']),
      activity: j['activity'], goal: j['goal'], diet: j['diet'],
      allergies: List<String>.from(j['allergies'] ?? []), targets: Targets.fromJson(j['targets']));

  Map<String, dynamic> toJson() => {
        'name': name, 'sex': sex, 'age': age, 'height_cm': heightCm, 'weight_kg': weightKg,
        'activity': activity, 'goal': goal, 'diet': diet, 'allergies': allergies,
      };

  Profile copyWith({String? name, String? sex, int? age, double? heightCm, double? weightKg, String? activity,
          String? goal, String? diet, List<String>? allergies}) =>
      Profile(name: name ?? this.name, sex: sex ?? this.sex, age: age ?? this.age, heightCm: heightCm ?? this.heightCm,
          weightKg: weightKg ?? this.weightKg, activity: activity ?? this.activity, goal: goal ?? this.goal,
          diet: diet ?? this.diet, allergies: allergies ?? this.allergies, targets: targets);
}

class ScanItem {
  final int id;
  final String detectedName;
  final String? foodName;
  final double grams, confidence, kcal, protein, carbs, fat, fiber;
  final bool needsConfirmation, userCorrected;
  const ScanItem({required this.id, required this.detectedName, this.foodName, required this.grams, required this.confidence,
      required this.kcal, required this.protein, required this.carbs, required this.fat, required this.fiber,
      required this.needsConfirmation, required this.userCorrected});

  String get label => foodName ?? detectedName;

  factory ScanItem.fromJson(Map<String, dynamic> j) => ScanItem(
      id: j['id'], detectedName: j['detected_name'], foodName: j['food_name'], grams: _d(j['grams']),
      confidence: _d(j['confidence']), kcal: _d(j['kcal']), protein: _d(j['protein']), carbs: _d(j['carbs']),
      fat: _d(j['fat']), fiber: _d(j['fiber']), needsConfirmation: j['needs_confirmation'], userCorrected: j['user_corrected']);
}

class ScanResult {
  final String id, status;
  final String? error;
  final List<ScanItem> items;
  final Totals totals;
  final int qualityScore, kcalMarginPct;
  final String qualityLabel;
  final List<String> allergenWarnings;
  const ScanResult({required this.id, required this.status, this.error, this.items = const [], this.totals = const Totals(),
      this.qualityScore = 0, this.qualityLabel = '', this.kcalMarginPct = 0, this.allergenWarnings = const []});

  bool get isDone => status == 'done';
  bool get isFailed => status == 'failed';

  factory ScanResult.fromJson(Map<String, dynamic> j) => ScanResult(
      id: j['id'], status: j['status'], error: j['error'],
      items: (j['items'] as List? ?? []).map((e) => ScanItem.fromJson(e)).toList(),
      totals: Totals.fromJson(j['totals'] ?? {}), qualityScore: j['quality_score'] ?? 0,
      qualityLabel: j['quality_label'] ?? '', kcalMarginPct: j['kcal_margin_pct'] ?? 0,
      allergenWarnings: List<String>.from(j['allergen_warnings'] ?? []));
}

DateTime _utc(String s) => DateTime.parse(s.endsWith('Z') || s.contains('+') ? s : '${s}Z').toLocal();

class Meal {
  final int id;
  final String? scanId;
  final String mealType, title;
  final DateTime eatenAt;
  final double kcal, protein, carbs, fat, fiber;
  final int qualityScore;
  final bool hasImage;
  const Meal({required this.id, this.scanId, required this.mealType, required this.title, required this.eatenAt,
      required this.kcal, required this.protein, required this.carbs, required this.fat, required this.fiber,
      required this.qualityScore, required this.hasImage});

  factory Meal.fromJson(Map<String, dynamic> j) => Meal(
      id: j['id'], scanId: j['scan_id'], mealType: j['meal_type'], title: j['title'], eatenAt: _utc(j['eaten_at']),
      kcal: _d(j['kcal']), protein: _d(j['protein']), carbs: _d(j['carbs']), fat: _d(j['fat']), fiber: _d(j['fiber']),
      qualityScore: j['quality_score'], hasImage: j['has_image'] ?? false);
}

class DaySummary {
  final Totals totals;
  final Targets targets;
  final List<Meal> meals;
  final double remainingProteinG;
  const DaySummary({required this.totals, required this.targets, required this.meals, required this.remainingProteinG});
  factory DaySummary.fromJson(Map<String, dynamic> j) => DaySummary(
      totals: Totals.fromJson(j['totals']), targets: Targets.fromJson(j['targets']),
      meals: (j['meals'] as List).map((e) => Meal.fromJson(e)).toList(), remainingProteinG: _d(j['remaining_protein_g']));
}

class Weekly {
  final List<Map<String, dynamic>> days;
  final Totals averages;
  final int adherencePct;
  final String headline;
  final List<String> insights, suggestions;
  const Weekly({required this.days, required this.averages, required this.adherencePct, required this.headline,
      required this.insights, required this.suggestions});
  factory Weekly.fromJson(Map<String, dynamic> j) => Weekly(
      days: List<Map<String, dynamic>>.from(j['days']), averages: Totals.fromJson(j['averages']),
      adherencePct: j['adherence_pct'], headline: j['headline'],
      insights: List<String>.from(j['insights']), suggestions: List<String>.from(j['suggestions']));
}
