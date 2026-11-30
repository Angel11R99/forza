import 'dart:async';
import 'dart:convert';

import 'profile_settings_repository.dart';

class MealPrepWeekState {
  const MealPrepWeekState({
    this.availableGrams = const {},
    this.purchasedFoodIds = const {},
  });

  final Map<String, int> availableGrams;
  final Set<String> purchasedFoodIds;

  factory MealPrepWeekState.fromJson(Map<String, Object?> json) {
    final rawAvailable = json['availableGrams'];
    final rawPurchased = json['purchasedFoodIds'];
    if (rawAvailable is! Map || rawPurchased is! List) {
      throw const FormatException('La lista de preparación no es válida.');
    }
    final available = <String, int>{};
    for (final entry in rawAvailable.entries) {
      if (entry.key is! String ||
          entry.key.trim().isEmpty ||
          entry.value is! int ||
          (entry.value as int) < 0 ||
          (entry.value as int) > 1000000) {
        throw const FormatException('La cantidad disponible no es válida.');
      }
      available[entry.key as String] = entry.value as int;
    }
    final purchased = rawPurchased.whereType<String>().toSet();
    if (purchased.length != rawPurchased.length ||
        purchased.any((id) => id.trim().isEmpty)) {
      throw const FormatException('La lista de compra no es válida.');
    }
    return MealPrepWeekState(
      availableGrams: Map.unmodifiable(available),
      purchasedFoodIds: Set.unmodifiable(purchased),
    );
  }

  Map<String, Object?> toJson() => {
    'availableGrams': availableGrams,
    'purchasedFoodIds': purchasedFoodIds.toList()..sort(),
  };
}

/// Stores optional shopping progress locally, grouped by the plan's week start.
class NutritionMealPrepRepository {
  NutritionMealPrepRepository({ProfilePreferencesStorage? storage})
    : _storage = storage ?? SharedProfilePreferencesStorage();

  static const _keyPrefix = 'nutrition_meal_prep_v1_';
  final ProfilePreferencesStorage _storage;
  Future<void> _queue = Future<void>.value();

  Future<MealPrepWeekState> load(DateTime weekStart, String planScope) async {
    final raw = await _storage.read(_key(weekStart, planScope));
    if (raw == null || raw.isEmpty) return const MealPrepWeekState();
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('La lista de preparación no es válida.');
    }
    return MealPrepWeekState.fromJson(Map<String, Object?>.from(decoded));
  }

  Future<MealPrepWeekState> setAvailableGrams(
    DateTime weekStart,
    String planScope,
    String foodId,
    int grams,
  ) => _serialized(() async {
    if (foodId.trim().isEmpty || grams < 0 || grams > 1000000) {
      throw const FormatException('La cantidad disponible no es válida.');
    }
    final current = await load(weekStart, planScope);
    final available = {...current.availableGrams, foodId: grams};
    return _save(
      weekStart,
      planScope,
      MealPrepWeekState(
        availableGrams: Map.unmodifiable(available),
        purchasedFoodIds: current.purchasedFoodIds,
      ),
    );
  });

  Future<MealPrepWeekState> setPurchased(
    DateTime weekStart,
    String planScope,
    String foodId,
    bool purchased,
  ) => _serialized(() async {
    if (foodId.trim().isEmpty) {
      throw const FormatException('El alimento no es válido.');
    }
    final current = await load(weekStart, planScope);
    final ids = {...current.purchasedFoodIds};
    if (purchased) {
      ids.add(foodId);
    } else {
      ids.remove(foodId);
    }
    return _save(
      weekStart,
      planScope,
      MealPrepWeekState(
        availableGrams: current.availableGrams,
        purchasedFoodIds: Set.unmodifiable(ids),
      ),
    );
  });

  Future<MealPrepWeekState> _save(
    DateTime weekStart,
    String planScope,
    MealPrepWeekState state,
  ) async {
    await _storage.write(
      _key(weekStart, planScope),
      jsonEncode(state.toJson()),
    );
    return state;
  }

  Future<T> _serialized<T>(Future<T> Function() action) async {
    final previous = _queue;
    final release = Completer<void>();
    _queue = release.future;
    await previous;
    try {
      return await action();
    } finally {
      release.complete();
    }
  }

  String _key(DateTime date, String planScope) =>
      '$_keyPrefix${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}_${Uri.encodeComponent(planScope)}';
}
