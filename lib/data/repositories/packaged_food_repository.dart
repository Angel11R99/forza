import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class PackagedFoodProduct {
  const PackagedFoodProduct({
    required this.barcode,
    required this.name,
    required this.fetchedAt,
    required this.sourceUrl,
    required this.nutrientsPer100g,
    this.brand,
    this.ingredients,
    this.allergens = const [],
    this.hasIngredientData = false,
  });

  final String barcode;
  final String name;
  final String? brand;
  final String? ingredients;
  final List<String> allergens;
  final bool hasIngredientData;
  final DateTime fetchedAt;
  final String sourceUrl;
  final Map<String, double?> nutrientsPer100g;

  Map<String, Object?> toJson() => {
    'barcode': barcode,
    'name': name,
    'brand': brand,
    'ingredients': ingredients,
    'allergens': allergens,
    'hasIngredientData': hasIngredientData,
    'fetchedAt': fetchedAt.toUtc().toIso8601String(),
    'sourceUrl': sourceUrl,
    'nutrientsPer100g': nutrientsPer100g,
  };

  factory PackagedFoodProduct.fromJson(Map<String, Object?> json) {
    final date = DateTime.tryParse(json['fetchedAt'] as String? ?? '');
    final rawAllergens = json['allergens'];
    final rawNutrients = json['nutrientsPer100g'];
    if (date == null || rawAllergens is! List || rawNutrients is! Map) {
      throw const FormatException('El producto guardado no es válido.');
    }
    final nutrients = <String, double?>{};
    for (final entry in rawNutrients.entries) {
      if (entry.key is! String ||
          (entry.value != null && entry.value is! num)) {
        throw const FormatException('Los nutrientes guardados no son válidos.');
      }
      nutrients[entry.key as String] = (entry.value as num?)?.toDouble();
    }
    return PackagedFoodProduct(
      barcode: json['barcode'] as String? ?? '',
      name: json['name'] as String? ?? '',
      brand: json['brand'] as String?,
      ingredients: json['ingredients'] as String?,
      allergens: rawAllergens.whereType<String>().toList(growable: false),
      hasIngredientData: json['hasIngredientData'] == true,
      fetchedAt: date,
      sourceUrl: json['sourceUrl'] as String? ?? '',
      nutrientsPer100g: Map.unmodifiable(nutrients),
    );
  }

  Map<String, Object?> toMealSnapshot() => {
    ...toJson(),
    'source': 'Open Food Facts',
    'sourceLicense': 'ODbL / Database Contents License',
  };
}

class PackagedFoodRepository {
  PackagedFoodRepository({
    SharedPreferencesAsync? preferences,
    http.Client? client,
    DateTime Function()? now,
  }) : _preferences = preferences ?? SharedPreferencesAsync(),
       _client = client ?? http.Client(),
       _now = now ?? DateTime.now;

  static const _cachePrefix = 'nutrition_off_product_v1_';
  static const _cacheMaxAge = Duration(days: 30);
  static const _fields =
      'code,product_name,product_name_es,brands,ingredients_text,ingredients_text_es,allergens_tags,nutriments';

  final SharedPreferencesAsync _preferences;
  final http.Client _client;
  final DateTime Function() _now;

  void dispose() => _client.close();

  Future<PackagedFoodProduct?> lookup(String rawBarcode) async {
    final barcode = normalizeBarcode(rawBarcode);
    if (barcode == null) throw const FormatException('Código no válido.');
    final cacheKey = '$_cachePrefix$barcode';
    final cached = await _readCache(cacheKey);
    if (cached != null && _now().difference(cached.fetchedAt) <= _cacheMaxAge) {
      return cached;
    }

    final uri = Uri.https(
      'world.openfoodfacts.org',
      '/api/v3/product/$barcode',
      {'fields': _fields},
    );
    try {
      final response = await _client
          .get(
            uri,
            headers: const {
              'User-Agent': 'FORZA/1.0 (https://github.com/Angel11R99/forza)',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 404) return null;
      if (response.statusCode != 200) {
        throw const FormatException('El catálogo externo no está disponible.');
      }
      final root = jsonDecode(utf8.decode(response.bodyBytes));
      if (root is! Map ||
          root['status'] == 'failure' ||
          root['product'] is! Map) {
        return null;
      }
      final product = Map<String, Object?>.from(root['product'] as Map);
      final snapshot = _parseProduct(barcode, product, uri);
      await _preferences.setString(cacheKey, jsonEncode(snapshot.toJson()));
      return snapshot;
    } on Object {
      if (cached != null) return cached;
      rethrow;
    }
  }

  Future<PackagedFoodProduct?> _readCache(String key) async {
    final raw = await _preferences.getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return PackagedFoodProduct.fromJson(Map<String, Object?>.from(decoded));
    } on Object {
      return null;
    }
  }

  PackagedFoodProduct _parseProduct(
    String barcode,
    Map<String, Object?> product,
    Uri uri,
  ) {
    String? text(Object? value) {
      if (value is! String) return null;
      final normalized = value.trim();
      return normalized.isEmpty ? null : normalized;
    }

    final name =
        text(product['product_name_es']) ?? text(product['product_name']);
    if (name == null) {
      throw const FormatException('El producto no tiene nombre.');
    }
    final rawNutrients = product['nutriments'];
    final nutriments = rawNutrients is Map
        ? Map<String, Object?>.from(rawNutrients)
        : const <String, Object?>{};
    double? amount(String key) {
      final value = nutriments[key];
      if (value is! num) return null;
      final result = value.toDouble();
      return result.isFinite && result >= 0 ? result : null;
    }

    final energyKj = amount('energy-kj_100g') ?? amount('energy_100g');
    final energy =
        amount('energy-kcal_100g') ??
        (energyKj == null ? null : energyKj / 4.184);
    final salt = amount('salt_100g');
    final allergens =
        (product['allergens_tags'] is List
                ? (product['allergens_tags']! as List).whereType<String>()
                : const <String>[])
            .map((value) => value.split(':').last.replaceAll('-', ' ').trim())
            .where((value) => value.isNotEmpty)
            .toSet()
            .toList(growable: false);
    final ingredients =
        text(product['ingredients_text_es']) ??
        text(product['ingredients_text']);
    return PackagedFoodProduct(
      barcode: barcode,
      name: name,
      brand: text(product['brands']),
      ingredients: ingredients,
      allergens: allergens,
      hasIngredientData:
          ingredients != null ||
          (product['allergens_tags'] is List &&
              (product['allergens_tags']! as List).isNotEmpty),
      fetchedAt: _now().toUtc(),
      sourceUrl: uri.toString(),
      nutrientsPer100g: Map.unmodifiable({
        'energyKcal': energy,
        'proteinG': amount('proteins_100g'),
        'fatG': amount('fat_100g'),
        'carbohydrateG': amount('carbohydrates_100g'),
        'fiberG': amount('fiber_100g'),
        'sugarsG': amount('sugars_100g'),
        'sodiumMg': salt == null ? null : salt * 393.4,
      }),
    );
  }

  static String? normalizeBarcode(String value) {
    final code = value.trim();
    if (!RegExp(r'^(?:\d{8}|\d{12,14})$').hasMatch(code)) return null;
    final payload = code.substring(0, code.length - 1);
    var sum = 0;
    var weight = 3;
    for (final digit in payload.split('').reversed) {
      sum += int.parse(digit) * weight;
      weight = weight == 3 ? 1 : 3;
    }
    final check = (10 - (sum % 10)) % 10;
    return check == int.parse(code[code.length - 1]) ? code : null;
  }
}
