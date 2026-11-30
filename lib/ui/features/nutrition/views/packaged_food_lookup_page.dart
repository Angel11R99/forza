import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../app/localization/localization_extensions.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../data/repositories/packaged_food_repository.dart';
import '../../../core/widgets/app_surface_card.dart';

class PackagedFoodLookupPage extends StatefulWidget {
  const PackagedFoodLookupPage({super.key});

  @override
  State<PackagedFoodLookupPage> createState() => _PackagedFoodLookupPageState();
}

class _PackagedFoodLookupPageState extends State<PackagedFoodLookupPage> {
  final _barcode = TextEditingController();
  final _repository = PackagedFoodRepository();
  final _scanner = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  PackagedFoodProduct? _product;
  bool _loading = false;
  bool _notFound = false;
  String? _error;

  @override
  void dispose() {
    _barcode.dispose();
    _repository.dispose();
    unawaited(_scanner.dispose());
    super.dispose();
  }

  Future<void> _lookup(String value) async {
    if (_loading) return;
    final code = PackagedFoodRepository.normalizeBarcode(value);
    if (code == null) {
      setState(() {
        _error = context.l10n.productLookupInvalidBarcode;
        _notFound = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _notFound = false;
    });
    try {
      try {
        await _scanner.stop();
      } on Object {
        // A manually entered barcode does not depend on camera state.
      }
      final product = await _repository.lookup(code);
      if (!mounted) return;
      setState(() {
        _product = product;
        _notFound = product == null;
      });
      if (product == null) {
        try {
          await _scanner.start();
        } on Object {
          // Manual barcode entry remains available without camera permission.
        }
      }
    } on Object {
      if (!mounted) return;
      setState(() => _error = context.l10n.productLookupUnavailable);
      try {
        await _scanner.start();
      } on Object {
        // Manual barcode entry remains available when the camera is unavailable.
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = _product;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.productLookupTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.x4),
          children: [
            Text(context.l10n.productLookupDescription),
            const SizedBox(height: AppSpacing.x3),
            if (product == null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 240,
                  child: MobileScanner(
                    controller: _scanner,
                    onDetect: (capture) {
                      final code = capture.barcodes
                          .map((barcode) => barcode.rawValue)
                          .whereType<String>()
                          .firstOrNull;
                      if (code != null) {
                        _barcode.text = code;
                        _lookup(code);
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.x3),
              TextField(
                controller: _barcode,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.search,
                onSubmitted: _lookup,
                decoration: InputDecoration(
                  labelText: context.l10n.productLookupManualCode,
                  helperText: context.l10n.productLookupManualHint,
                  helperMaxLines: 2,
                ),
              ),
              const SizedBox(height: AppSpacing.x2),
              FilledButton.icon(
                onPressed: _loading ? null : () => _lookup(_barcode.text),
                icon: _loading
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.search_rounded),
                label: Text(
                  _loading
                      ? context.l10n.productLookupSearching
                      : context.l10n.productLookupSearch,
                ),
              ),
              if (_notFound) ...[
                const SizedBox(height: AppSpacing.x3),
                Text(context.l10n.productLookupNotFound),
              ],
              if (_error case final error?) ...[
                const SizedBox(height: AppSpacing.x3),
                Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ] else ...[
              AppSurfaceCard(
                expand: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (product.brand case final brand?) ...[
                      const SizedBox(height: AppSpacing.x1),
                      Text(brand),
                    ],
                    const SizedBox(height: AppSpacing.x3),
                    Text(context.l10n.productLookupPer100g),
                    const SizedBox(height: AppSpacing.x1),
                    for (final nutrient in product.nutrientsPer100g.entries)
                      if (nutrient.value != null)
                        Text(
                          '${_nutrientLabel(context, nutrient.key)}: ${nutrient.value!.toStringAsFixed(1)}',
                        ),
                    const SizedBox(height: AppSpacing.x3),
                    Text(
                      product.ingredients ??
                          context.l10n.productLookupIngredientsMissing,
                    ),
                    const SizedBox(height: AppSpacing.x2),
                    Text(
                      product.allergens.isEmpty
                          ? context.l10n.productLookupAllergensUnknown
                          : '${context.l10n.productLookupAllergens}: ${product.allergens.join(', ')}',
                    ),
                    const SizedBox(height: AppSpacing.x2),
                    Text(context.l10n.productLookupVerifyLabel),
                    const SizedBox(height: AppSpacing.x2),
                    Text(context.l10n.productLookupAttribution),
                    Text(
                      context.l10n.productLookupUpdated(
                        MaterialLocalizations.of(context)
                            .formatMediumDate(product.fetchedAt.toLocal()),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.x3),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(product),
                child: Text(context.l10n.productLookupUseProduct),
              ),
              TextButton(
                onPressed: () async {
                  setState(() => _product = null);
                  await _scanner.start();
                },
                child: Text(context.l10n.productLookupScanAnother),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _nutrientLabel(BuildContext context, String key) => switch (key) {
    'energyKcal' => context.l10n.nutritionNutrientEnergy,
    'proteinG' => context.l10n.nutritionNutrientProtein,
    'fatG' => context.l10n.nutritionNutrientFat,
    'carbohydrateG' => context.l10n.nutritionNutrientCarbohydrate,
    'fiberG' => context.l10n.nutritionNutrientFiber,
    'sugarsG' => context.l10n.nutritionNutrientSugars,
    'sodiumMg' => context.l10n.nutritionNutrientSodium,
    _ => key,
  };
}
