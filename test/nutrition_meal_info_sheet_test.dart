import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forza/app/localization/generated/app_localizations.dart';
import 'package:forza/app/theme/app_theme.dart';
import 'package:forza/domain/models/nutrition/nutrition_catalog.dart';
import 'package:forza/domain/models/nutrition/nutrition_models.dart';
import 'package:forza/domain/use_cases/nutrition_week_planner.dart';
import 'package:forza/ui/features/nutrition/widgets/nutrition_meal_info_sheet.dart';

void main() {
  testWidgets('shows per-ingredient values and a clickable source in Spanish', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const Locale('es')));

    expect(find.text('Huevo entero · 50 g'), findsOneWidget);
    expect(find.textContaining('Proteína (g): 6.2'), findsNWidgets(2));
    expect(find.text('Abrir fuente: USDA FoodData Central'), findsOneWidget);
    expect(find.textContaining('El planificador no la puntúa'), findsOneWidget);
  });

  testWidgets('respects hidden energy estimates and uses English copy', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const Locale('en'), hideCalorieMetrics: true));

    expect(find.text('Egg · 50 g'), findsOneWidget);
    expect(find.textContaining('Protein (g): 6.2'), findsNWidgets(2));
    expect(find.textContaining('Energy (kcal)'), findsNothing);
    expect(
      find.widgetWithText(TextButton, 'Open source: USDA FoodData Central'),
      findsOneWidget,
    );
  });
}

Widget _app(Locale locale, {bool hideCalorieMetrics = false}) => MaterialApp(
  theme: AppTheme.light,
  locale: locale,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  home: Scaffold(
    body: NutritionMealInfoSheet(
      meal: PlannedMeal(
        id: 'meal-1',
        recipeId: 'recipe-1',
        titleEn: 'Egg and oats',
        titleEs: 'Huevo y avena',
        servings: 1,
        ingredients: const [PlannedIngredient(foodId: 'egg', grams: 50)],
        nutrients: const {'proteinG': 6.2, 'energyKcal': 74},
      ),
      catalog: _catalog,
      hideCalorieMetrics: hideCalorieMetrics,
    ),
  ),
);

final _catalog = NutritionCatalog(
  version: 'test',
  scope: const NutritionCatalogScope(
    nutrition: 'test data',
    regionalAccess: 'unknown',
    price: 'unknown',
    offline: true,
  ),
  sources: [
    NutritionCatalogSource(
      id: 'usda',
      name: 'USDA FoodData Central',
      version: 'test',
      license: 'CC0',
      url: 'https://fdc.nal.usda.gov/',
      accessedAt: DateTime.utc(2026, 1, 1),
    ),
  ],
  foods: [
    NutritionCatalogFood(
      id: 'egg',
      sourceId: 'usda',
      sourceRecordId: 1,
      name: 'Egg',
      nameEs: 'Huevo entero',
      preparationState: 'as described by source',
      sourcePublicationDate: '2026-01-01',
      nutrientsPer100g: const {
        'energyKcal': 148,
        'proteinG': 12.4,
        'fatG': null,
        'carbohydrateG': null,
        'fiberG': null,
        'sugarsG': null,
        'sodiumMg': null,
        'calciumMg': null,
        'ironMg': null,
        'potassiumMg': null,
        'vitaminCMg': null,
        'vitaminARaeUg': null,
        'vitaminB12Ug': null,
      },
      nutrientDataPoints: const {},
      aliases: const [],
      allergenKnowledge: AllergenKnowledge.unknown,
      allergens: const [],
      access: const FoodAccess(),
    ),
  ],
  recipes: const [],
);
