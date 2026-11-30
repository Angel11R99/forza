import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forza/app/localization/generated/app_localizations.dart';
import 'package:forza/app/theme/app_theme.dart';
import 'package:forza/data/repositories/profile_settings_repository.dart';
import 'package:forza/data/repositories/nutrition_catalog_repository.dart';
import 'package:forza/data/repositories/nutrition_meal_log_repository.dart';
import 'package:forza/data/repositories/hydration_repository.dart';
import 'package:forza/data/repositories/nutrition_review_repository.dart';
import 'package:forza/data/repositories/private_nutrition_recipe_repository.dart';
import 'package:forza/domain/models/nutrition/nutrition_models.dart';
import 'package:forza/domain/models/nutrition/private_nutrition_recipe.dart';
import 'package:forza/domain/models/nutrition/hydration_models.dart';
import 'package:forza/ui/core/feedback/app_feedback.dart';
import 'package:forza/ui/features/nutrition/views/nutrition_home_page.dart';
import 'package:forza/ui/features/profile/models/profile_settings.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
  });

  testWidgets('meal information opens from the recommendation card', (
    tester,
  ) async {
    final profileRepository = ProfileSettingsRepository(
      storage: _MemoryStorage(),
    );
    await profileRepository.saveNutritionProfile(
      NutritionProfile(
        id: 'meal-info-profile',
        version: 1,
        updatedAt: DateTime.now(),
        mealsPerDay: 3,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        scaffoldMessengerKey: AppFeedback.messengerKey,
        locale: const Locale('en'),
        theme: AppTheme.light,
        localizationsDelegates: [
          ...AppLocalizations.localizationsDelegates,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: NutritionHomePage(
          profileRepository: profileRepository,
          reviewRepository: NutritionReviewRepository(
            storage: _MemoryStorage(),
          ),
          trainingSettings: const TrainingSettings(),
          catalogRepository: NutritionCatalogRepository(
            loadAsset: () async => _catalogJson,
          ),
          mealLogRepository: NutritionMealLogRepository(
            storage: _MealLogMemoryStorage(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    final info = find.byTooltip('Why this meal?').first;
    expect(info, findsOneWidget);
    await tester.tap(info);
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Banana bowl'), findsNWidgets(2));
    expect(find.text('Ingredients and estimated contribution'), findsOneWidget);
    expect(find.text('Open source: Fixture'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('creates, favorites and quick logs a private recipe snapshot', (
    tester,
  ) async {
    final profileRepository = ProfileSettingsRepository(
      storage: _MemoryStorage(),
    );
    await profileRepository.saveNutritionProfile(
      NutritionProfile(
        id: 'private-recipe-profile',
        version: 1,
        updatedAt: DateTime.now(),
        mealsPerDay: 3,
      ),
    );
    final mealLog = NutritionMealLogRepository(
      storage: _MealLogMemoryStorage(),
    );
    final favorites = PrivateNutritionRecipeRepository(
      preferences: SharedPreferencesAsync(),
    );
    await tester.pumpWidget(
      MaterialApp(
        scaffoldMessengerKey: AppFeedback.messengerKey,
        locale: const Locale('en'),
        theme: AppTheme.light,
        localizationsDelegates: [
          ...AppLocalizations.localizationsDelegates,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: NutritionHomePage(
          profileRepository: profileRepository,
          reviewRepository: NutritionReviewRepository(
            storage: _MemoryStorage(),
          ),
          trainingSettings: const TrainingSettings(),
          catalogRepository: NutritionCatalogRepository(
            loadAsset: () async => _catalogJson,
          ),
          mealLogRepository: mealLog,
        ),
      ),
    );
    await _pumpUntilLoaded(tester);
    await tester.tap(find.text('Recipes'));
    await _pumpUntilLoaded(tester);
    await tester.enterText(
      find.byKey(const Key('nutrition-recipe-search')),
      'bowl',
    );
    await _pumpUntilLoaded(tester);
    expect(find.text('Banana bowl'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('nutrition-recipe-search')),
      'not found',
    );
    await _pumpUntilLoaded(tester);
    expect(find.text('Banana bowl'), findsNothing);
    expect(find.text('No recipes match your search.'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('nutrition-recipe-search')),
      '',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create recipe'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('private-recipe-title')),
      'Banana snack',
    );
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Banana').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('private-recipe-amount-0')),
      '120',
    );
    await tester.enterText(
      find.byKey(const Key('private-recipe-servings')),
      '2',
    );
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();

    expect((await favorites.loadAll()).single.title, 'Banana snack');
    expect((await favorites.loadAll()).single.ingredients.single.unit, 'g');
    expect(find.text('Banana snack'), findsOneWidget);
    await tester.tap(find.byTooltip('Favorite'));
    await tester.pumpAndSettle();
    expect((await favorites.loadAll()).single.isFavorite, isTrue);
    await tester.tap(find.text('Log meal').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();
    final entry = (await mealLog.loadAll()).single;
    expect(entry.notes, 'Banana snack');
    expect(entry.recipeId, startsWith('private:'));
    expect(entry.nutrientEstimates['energyKcal'], 54);
    expect(find.text('Undo'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(await mealLog.loadAll(), isEmpty);
    await tester.tap(find.text('Log meal').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Pin to plan'));
    await tester.pumpAndSettle();
    expect((await favorites.loadAll()).single.isPinned, isTrue);
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Add to favorites').first);
    await tester.tap(find.byTooltip('Add to favorites').first);
    await tester.pumpAndSettle();
    expect(await favorites.loadCatalogFavorites(), {'recipe-1'});
    await tester.ensureVisible(find.text('Log meal').last);
    await tester.tap(find.text('Log meal').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();
    final entries = await mealLog.loadAll();
    expect(entries, hasLength(2));
    expect(
      entries.where((entry) => entry.nutrientEstimates['energyKcal'] == 54),
      hasLength(1),
    );
    expect(
      entries.where((entry) => entry.nutrientEstimates['energyKcal'] == 90),
      hasLength(1),
    );
    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    expect(find.text('Banana snack'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'review answers keep the existing plan until a proposal is accepted',
    (tester) async {
      final profileStorage = _MemoryStorage();
      final repository = ProfileSettingsRepository(storage: profileStorage);
      await repository.saveNutritionProfile(
        NutritionProfile(
          id: 'review-profile',
          version: 1,
          updatedAt: DateTime.now(),
          mealsPerDay: 3,
        ),
      );
      final reviewRepository = NutritionReviewRepository(
        storage: _MemoryStorage(),
      );
      await tester.pumpWidget(
        MaterialApp(
          scaffoldMessengerKey: AppFeedback.messengerKey,
          locale: const Locale('en'),
          theme: AppTheme.light,
          localizationsDelegates: [
            ...AppLocalizations.localizationsDelegates,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: NutritionHomePage(
            profileRepository: repository,
            reviewRepository: reviewRepository,
            trainingSettings: const TrainingSettings(),
            catalogRepository: NutritionCatalogRepository(
              loadAsset: () async => _catalogJson,
            ),
            mealLogRepository: NutritionMealLogRepository(
              storage: _MealLogMemoryStorage(),
            ),
            hydrationRepository: HydrationRepository(
              storage: _HydrationMemoryStorage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Review your plan'));
      await tester.pumpAndSettle();

      expect(find.text('How has your energy felt?'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, -2000));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep current plan'));
      await tester.pumpAndSettle();

      expect((await repository.loadNutritionProfile())?.version, 1);
      expect((await reviewRepository.load()).feedback['energy'], 'skip');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('preference draft is applied only after accepting its preview', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = ProfileSettingsRepository(storage: _MemoryStorage());
    await repository.saveNutritionProfile(
      NutritionProfile(
        id: 'review-preview-profile',
        version: 1,
        updatedAt: DateTime.now(),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        scaffoldMessengerKey: AppFeedback.messengerKey,
        locale: const Locale('en'),
        theme: AppTheme.light,
        localizationsDelegates: [
          ...AppLocalizations.localizationsDelegates,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: NutritionHomePage(
          profileRepository: repository,
          reviewRepository: NutritionReviewRepository(
            storage: _MemoryStorage(),
          ),
          trainingSettings: const TrainingSettings(),
          catalogRepository: NutritionCatalogRepository(
            loadAsset: () async => _catalogJson,
          ),
          mealLogRepository: NutritionMealLogRepository(
            storage: _MealLogMemoryStorage(),
          ),
          hydrationRepository: HydrationRepository(
            storage: _HydrationMemoryStorage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Review your plan'));
    await tester.pumpAndSettle();
    final reviewScroll = find
        .ancestor(
          of: find.byType(DropdownButtonFormField<String>).first,
          matching: find.byType(Scrollable),
        )
        .last;
    await tester.scrollUntilVisible(
      find.text('Preview preference changes'),
      300,
      scrollable: reviewScroll,
    );
    await tester.tap(find.text('Preview preference changes'));
    await tester.pump(const Duration(milliseconds: 400));
    await _pumpUntilLoaded(tester);

    await tester.tap(find.byType(TextFormField).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    final profileScroll = find
        .ancestor(
          of: find.byType(TextFormField).first,
          matching: find.byType(Scrollable),
        )
        .last;
    await tester.scrollUntilVisible(
      find.text('Save'),
      400,
      scrollable: profileScroll,
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect((await repository.loadNutritionProfile())?.version, 1);
    await tester.scrollUntilVisible(
      find.text('Plan preview'),
      300,
      scrollable: reviewScroll,
    );
    expect(find.text('Plan preview'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Accept preview'),
      300,
      scrollable: reviewScroll,
    );
    await tester.tap(find.text('Accept preview'));
    await tester.pumpAndSettle();

    final saved = await repository.loadNutritionProfile();
    expect(saved?.version, 2);
    expect(saved?.ageYears, 18);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'nutrition tabs fit 320 dp at 2x text in both locales and themes',
    (tester) async {
      const catalogJson = _catalogJson;
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final locale in [const Locale('es'), const Locale('en')]) {
        for (final dark in [false, true]) {
          final repository = ProfileSettingsRepository(
            storage: _MemoryStorage(),
          );
          await repository.saveNutritionProfile(
            NutritionProfile(
              id: 'test-profile',
              version: 1,
              updatedAt: DateTime.now().subtract(const Duration(days: 15)),
              mealsPerDay: 3,
            ),
          );
          await PrivateNutritionRecipeRepository(
            preferences: SharedPreferencesAsync(),
          ).save(
            PrivateNutritionRecipe(
              id: 'responsive-private-recipe',
              title: 'A very long personal banana breakfast recipe',
              ingredients: const [
                PrivateRecipeIngredient(foodId: 'food-1', grams: 100),
              ],
              servings: 1,
              updatedAt: DateTime.now(),
              instructions: const ['Mix the ingredients and serve when ready.'],
              isFavorite: true,
            ),
          );
          await tester.pumpWidget(
            MaterialApp(
              scaffoldMessengerKey: AppFeedback.messengerKey,
              locale: locale,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: dark ? ThemeMode.dark : ThemeMode.light,
              localizationsDelegates: [
                ...AppLocalizations.localizationsDelegates,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              ),
              home: NutritionHomePage(
                key: ValueKey('$locale-$dark'),
                profileRepository: repository,
                reviewRepository: NutritionReviewRepository(
                  storage: _MemoryStorage(),
                ),
                trainingSettings: const TrainingSettings(),
                mealLogRepository: NutritionMealLogRepository(
                  storage: _MealLogMemoryStorage(),
                ),
                catalogRepository: NutritionCatalogRepository(
                  loadAsset: () async => catalogJson,
                ),
                hydrationRepository: HydrationRepository(
                  storage: _HydrationMemoryStorage(),
                ),
                initialTab: 2,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          final todayTab = locale.languageCode == 'es' ? 'Hoy' : 'Today';
          await tester.ensureVisible(find.text(todayTab));
          await tester.tap(find.text(todayTab));
          await tester.pumpAndSettle();
          final hydrationTitle = locale.languageCode == 'es'
              ? 'Agua y bebidas'
              : 'Water and drinks';
          await tester.scrollUntilVisible(
            find.text(hydrationTitle),
            240,
            scrollable: find.byType(Scrollable).last,
          );
          await tester.pumpAndSettle();
          expect(find.text(hydrationTitle), findsOneWidget);
          expect(
            find.text(
              locale.languageCode == 'es'
                  ? 'Plan semanal orientativo'
                  : 'Suggested weekly plan',
            ),
            findsOneWidget,
          );
          final shoppingTab = locale.languageCode == 'es'
              ? 'Compras'
              : 'Shopping';
          await tester.ensureVisible(find.text(shoppingTab));
          await tester.pumpAndSettle();
          await tester.tap(find.text(shoppingTab));
          await tester.pumpAndSettle();
          expect(find.byType(NutritionHomePage), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      }
    },
  );

  testWidgets('shows welcome and opens optional profile setup', (tester) async {
    const catalogJson = _catalogJson;
    final repository = ProfileSettingsRepository(storage: _MemoryStorage());
    final hydration = HydrationRepository(storage: _HydrationMemoryStorage());
    await tester.pumpWidget(
      MaterialApp(
        scaffoldMessengerKey: AppFeedback.messengerKey,
        locale: const Locale('en'),
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        localizationsDelegates: [
          ...AppLocalizations.localizationsDelegates,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: NutritionHomePage(
          profileRepository: repository,
          reviewRepository: NutritionReviewRepository(
            storage: _MemoryStorage(),
          ),
          trainingSettings: const TrainingSettings(),
          mealLogRepository: NutritionMealLogRepository(
            storage: _MealLogMemoryStorage(),
          ),
          catalogRepository: NutritionCatalogRepository(
            loadAsset: () async => catalogJson,
          ),
          hydrationRepository: hydration,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Water and drinks'), findsOneWidget);
    await tester.tap(find.text('Glass · 250 ml'));
    await tester.pumpAndSettle();
    expect((await hydration.load()).entries, hasLength(1));
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Set preferences'), findsOneWidget);
    await tester.tap(find.text('Set preferences'));
    await tester.pump(const Duration(milliseconds: 400));
    await _pumpUntilLoaded(tester);
    expect(find.text('Date of birth'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('records quick hydration and supports undo', (tester) async {
    final profile = ProfileSettingsRepository(storage: _MemoryStorage());
    await profile.saveNutritionProfile(
      NutritionProfile(
        id: 'water-test',
        version: 1,
        updatedAt: DateTime.utc(2026, 11, 27),
      ),
    );
    final hydration = HydrationRepository(storage: _HydrationMemoryStorage());
    await tester.pumpWidget(
      MaterialApp(
        scaffoldMessengerKey: AppFeedback.messengerKey,
        locale: const Locale('en'),
        theme: AppTheme.light,
        localizationsDelegates: [
          ...AppLocalizations.localizationsDelegates,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: NutritionHomePage(
          profileRepository: profile,
          reviewRepository: NutritionReviewRepository(
            storage: _MemoryStorage(),
          ),
          trainingSettings: const TrainingSettings(),
          catalogRepository: NutritionCatalogRepository(
            loadAsset: () async => _catalogJson,
          ),
          mealLogRepository: NutritionMealLogRepository(
            storage: _MealLogMemoryStorage(),
          ),
          hydrationRepository: hydration,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Glass · 250 ml'));
    await tester.pumpAndSettle();
    expect((await hydration.load()).entries, hasLength(1));
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect((await hydration.load()).entries, isEmpty);

    await tester.tap(find.text('Custom amount'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<HydrationDrinkType>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Other beverage').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '1250');
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();
    expect((await hydration.load()).entries.single.amountMl, 1250);
    expect(
      (await hydration.load()).entries.single.drinkType,
      HydrationDrinkType.otherBeverage,
    );
    expect(find.text('Added 1.25 L'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect((await hydration.load()).entries, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('does not show meals when a restricted allergen is unknown', (
    tester,
  ) async {
    final repository = ProfileSettingsRepository(storage: _MemoryStorage());
    await repository.saveNutritionProfile(
      NutritionProfile(
        id: 'allergy-profile',
        version: 1,
        updatedAt: DateTime.utc(2026, 11, 27),
        restrictions: const [
          FoodRestriction(type: FoodRestrictionType.allergy, value: 'peanut'),
        ],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        scaffoldMessengerKey: AppFeedback.messengerKey,
        locale: const Locale('en'),
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        localizationsDelegates: [
          ...AppLocalizations.localizationsDelegates,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: NutritionHomePage(
          profileRepository: repository,
          reviewRepository: NutritionReviewRepository(
            storage: _MemoryStorage(),
          ),
          trainingSettings: const TrainingSettings(),
          hydrationRepository: HydrationRepository(
            storage: _HydrationMemoryStorage(),
          ),
          mealLogRepository: NutritionMealLogRepository(
            storage: _MealLogMemoryStorage(),
          ),
          catalogRepository: NutritionCatalogRepository(
            loadAsset: () async => _catalogJson,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'We can’t build a menu that meets your restrictions with the available data.',
      ),
      findsOneWidget,
    );
    expect(find.text('Banana bowl'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('logs an unplanned food and shows it in history', (tester) async {
    final repository = ProfileSettingsRepository(storage: _MemoryStorage());
    final historyStorage = _MealLogMemoryStorage();
    final mealLogRepository = NutritionMealLogRepository(
      storage: historyStorage,
    );
    await tester.pumpWidget(
      MaterialApp(
        scaffoldMessengerKey: AppFeedback.messengerKey,
        locale: const Locale('en'),
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        localizationsDelegates: [
          ...AppLocalizations.localizationsDelegates,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: NutritionHomePage(
          profileRepository: repository,
          reviewRepository: NutritionReviewRepository(
            storage: _MemoryStorage(),
          ),
          trainingSettings: const TrainingSettings(),
          hydrationRepository: HydrationRepository(
            storage: _HydrationMemoryStorage(),
          ),
          catalogRepository: NutritionCatalogRepository(
            loadAsset: () async => _catalogJson,
          ),
          mealLogRepository: mealLogRepository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Log another food'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Banana');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Banana').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '150');
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();

    final entries = await mealLogRepository.loadAll();
    expect(entries, hasLength(1));
    expect(
      entries.any(
        (entry) =>
            entry.type == MealEntryType.manual && entry.quantityGrams == 150,
      ),
      isTrue,
    );
    await tester.ensureVisible(find.text('History'));
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Banana'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _MemoryStorage implements ProfilePreferencesStorage {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

Future<void> _pumpUntilLoaded(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 400));
  for (var attempt = 0; attempt < 50; attempt++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (find.byType(CircularProgressIndicator).evaluate().isEmpty) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
  }
  fail('Nutrition page did not finish loading.');
}

class _MealLogMemoryStorage implements NutritionMealLogStorage {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

class _HydrationMemoryStorage implements HydrationStorage {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String value) async => this.value = value;
}

const _catalogJson = '''
{
  "version":"test-1",
  "scope":{"nutrition":"test","regionalAccess":"unknown","price":"unknown","offline":true},
  "sources":[{"id":"source","name":"Fixture","version":"1","license":"test","url":"https://example.test/food","accessedAt":"2026-11-27T00:00:00Z"}],
  "foods":[{"id":"food-1","sourceId":"source","sourceRecordId":1,"name":"Banana","nameEs":"Banano","preparationState":"raw","sourcePublicationDate":"2026-01-01","nutrientsPer100g":{"energyKcal":90,"proteinG":1,"fatG":0.3,"carbohydrateG":20,"fiberG":2,"sugarsG":10,"sodiumMg":1,"calciumMg":5,"ironMg":0.3,"potassiumMg":300,"vitaminCMg":8,"vitaminARaeUg":3,"vitaminB12Ug":null},"nutrientDataPoints":{},"aliases":[],"allergenKnowledge":"unknown","allergens":[],"dietaryPatterns":["vegetarian","pescatarian","vegan"],"portions":[],"access":{"availability":"unknown","relativeCost":"unknown"}}],
  "recipes":[{"id":"recipe-1","version":1,"titleEn":"Banana bowl","titleEs":"Plato de banano","servings":1,"ingredients":[{"foodId":"food-1","grams":100}],"stepsEn":["Serve."],"stepsEs":["Sirve."],"dietaryPatterns":["vegetarian","pescatarian","vegan"]}]
}
''';
