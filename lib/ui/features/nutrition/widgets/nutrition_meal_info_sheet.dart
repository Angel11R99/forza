import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/localization/localization_extensions.dart';
import '../../../../app/localization/generated/app_localizations.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../domain/models/nutrition/nutrition_catalog.dart';
import '../../../../domain/use_cases/nutrition_week_planner.dart';
import '../../../core/widgets/app_surface_card.dart';

class NutritionMealInfoSheet extends StatelessWidget {
  const NutritionMealInfoSheet({
    super.key,
    required this.meal,
    required this.catalog,
    this.hideCalorieMetrics = false,
  });

  final PlannedMeal meal;
  final NutritionCatalog catalog;
  final bool hideCalorieMetrics;

  static const _nutrients = <String>[
    'energyKcal',
    'proteinG',
    'carbohydrateG',
    'fatG',
    'fiberG',
    'sugarsG',
    'sodiumMg',
    'calciumMg',
    'ironMg',
    'potassiumMg',
    'vitaminCMg',
    'vitaminARaeUg',
    'vitaminB12Ug',
  ];

  @override
  Widget build(BuildContext context) {
    final spanish = Localizations.localeOf(context).languageCode == 'es';
    final title = spanish ? meal.titleEs : meal.titleEn;
    return SafeArea(
      child: FractionallySizedBox(
        heightFactor: 0.92,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.x4),
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.x2),
            Text(context.l10n.nutritionMealRecommendationReason),
            const SizedBox(height: AppSpacing.x4),
            Text(
              context.l10n.nutritionMealIngredientDetails,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.x2),
            for (final ingredient in meal.ingredients) ...[
              _IngredientContribution(
                ingredient: ingredient,
                food: _findFood(ingredient.foodId),
                source: _findSource(ingredient.foodId),
                spanish: spanish,
                hideCalorieMetrics: hideCalorieMetrics,
              ),
              const SizedBox(height: AppSpacing.x2),
            ],
            Text(
              context.l10n.nutritionMealTotal,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.x2),
            _NutrientValues(
              values: meal.nutrients,
              hideCalorieMetrics: hideCalorieMetrics,
            ),
            const SizedBox(height: AppSpacing.x3),
            Text(
              context.l10n.nutritionMealEstimateNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  NutritionCatalogFood? _findFood(String id) {
    for (final food in catalog.foods) {
      if (food.id == id) return food;
    }
    return null;
  }

  NutritionCatalogSource? _findSource(String foodId) {
    final food = _findFood(foodId);
    if (food == null) return null;
    for (final source in catalog.sources) {
      if (source.id == food.sourceId) return source;
    }
    return null;
  }
}

class _IngredientContribution extends StatelessWidget {
  const _IngredientContribution({
    required this.ingredient,
    required this.food,
    required this.source,
    required this.spanish,
    required this.hideCalorieMetrics,
  });

  final PlannedIngredient ingredient;
  final NutritionCatalogFood? food;
  final NutritionCatalogSource? source;
  final bool spanish;
  final bool hideCalorieMetrics;

  @override
  Widget build(BuildContext context) {
    final name = food == null
        ? ingredient.foodId
        : spanish
        ? food!.nameEs
        : food!.name;
    final values = <String, double?>{
      for (final key in NutritionMealInfoSheet._nutrients)
        key: food?.nutrient(key) == null
            ? null
            : food!.nutrient(key)! * ingredient.grams / 100,
    };
    return AppSurfaceCard(
      expand: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$name · ${_format(ingredient.grams)} g'),
          const SizedBox(height: AppSpacing.x1),
          _NutrientValues(
            values: values,
            hideCalorieMetrics: hideCalorieMetrics,
          ),
          if (source != null) ...[
            const SizedBox(height: AppSpacing.x1),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _openSource(context, source!),
                icon: const Icon(Icons.open_in_new_rounded),
                label: Text(
                  context.l10n.nutritionMealSource(source!.name),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openSource(
    BuildContext context,
    NutritionCatalogSource source,
  ) async {
    final uri = Uri.tryParse(source.url);
    if (uri == null || !{'https', 'http'}.contains(uri.scheme)) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class _NutrientValues extends StatelessWidget {
  const _NutrientValues({
    required this.values,
    required this.hideCalorieMetrics,
  });

  final Map<String, double?> values;
  final bool hideCalorieMetrics;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final available = <String>[];
    for (final key in NutritionMealInfoSheet._nutrients) {
      if ((key == 'energyKcal' && hideCalorieMetrics) || values[key] == null) {
        continue;
      }
      available.add('${_label(l10n, key)}: ${_format(values[key]!)}');
    }
    if (available.isEmpty) {
      return Text(l10n.nutritionMealNoNutrientValues);
    }
    return Wrap(
      spacing: AppSpacing.x2,
      runSpacing: AppSpacing.x1,
      children: [for (final value in available) Chip(label: Text(value))],
    );
  }

  String _label(AppLocalizations l10n, String key) => switch (key) {
    'energyKcal' => l10n.nutritionNutrientEnergy,
    'proteinG' => l10n.nutritionNutrientProtein,
    'fatG' => l10n.nutritionNutrientFat,
    'carbohydrateG' => l10n.nutritionNutrientCarbohydrate,
    'fiberG' => l10n.nutritionNutrientFiber,
    'sugarsG' => l10n.nutritionNutrientSugars,
    'sodiumMg' => l10n.nutritionNutrientSodium,
    'calciumMg' => l10n.nutritionNutrientCalcium,
    'ironMg' => l10n.nutritionNutrientIron,
    'potassiumMg' => l10n.nutritionNutrientPotassium,
    'vitaminCMg' => l10n.nutritionNutrientVitaminC,
    'vitaminARaeUg' => l10n.nutritionNutrientVitaminA,
    'vitaminB12Ug' => l10n.nutritionNutrientVitaminB12,
    _ => key,
  };
}

String _format(double value) => value == value.roundToDouble()
    ? value.toStringAsFixed(0)
    : value.toStringAsFixed(1);
