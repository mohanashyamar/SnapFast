import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/vision.dart';

class PackagedFood {
  const PackagedFood({
    required this.code,
    required this.name,
    required this.brand,
    required this.kcal100,
    required this.p100,
    required this.c100,
    required this.f100,
    this.fiber100 = 0,
    this.sugar100 = 0,
    this.sodiumMg100 = 0,
    this.servingG,
  });

  final String code;
  final String name;
  final String? brand;
  final double kcal100;
  final double p100;
  final double c100;
  final double f100;
  final double fiber100;
  final double sugar100;
  final double sodiumMg100;
  final double? servingG;

  MealItem item([double? grams]) {
    final g = grams ?? servingG ?? 100;
    final label = brand == null || brand!.isEmpty ? name : '$name ($brand)';
    return MealItem(
      name: label,
      grams: g.round(),
      kcal: (kcal100 * g / 100).round(),
      p: p100 * g / 100,
      c: c100 * g / 100,
      f: f100 * g / 100,
      fiber: fiber100 * g / 100,
      sugar: sugar100 * g / 100,
      sodium: sodiumMg100 * g / 100,
    );
  }

  static PackagedFood? parse(Map<String, dynamic> product, String? code) {
    final n = product['nutriments'];
    if (n is! Map) return null;
    final name = product['product_name']?.toString().trim() ?? '';
    if (name.isEmpty) return null;
    final kcalRaw = n['energy-kcal_100g'];
    final energy = n['energy_100g'];
    final double? kcal = kcalRaw is num
        ? kcalRaw.toDouble()
        : energy is num
            ? energy.toDouble() / 4.184
            : null;
    if (kcal == null) return null;
    final brand = product['brands']?.toString().split(',').first.trim();
    final serving = product['serving_quantity'];
    return PackagedFood(
      code: code ?? product['code']?.toString() ?? '',
      name: name,
      brand: (brand == null || brand.isEmpty) ? null : brand,
      kcal100: kcal,
      p100: (n['proteins_100g'] as num?)?.toDouble() ?? 0,
      c100: (n['carbohydrates_100g'] as num?)?.toDouble() ?? 0,
      f100: (n['fat_100g'] as num?)?.toDouble() ?? 0,
      fiber100: (n['fiber_100g'] as num?)?.toDouble() ?? 0,
      sugar100: (n['sugars_100g'] as num?)?.toDouble() ?? 0,
      sodiumMg100: ((n['sodium_100g'] as num?)?.toDouble() ?? 0) * 1000,
      servingG: serving is num && serving > 0 ? serving.toDouble() : null,
    );
  }
}

class OpenFoodFacts {
  OpenFoodFacts({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  static const userAgent = 'SnapFast/2.0 (Flutter; https://github.com/mohanashyamar/SnapFast)';
  static const _fields = 'code,product_name,brands,nutriments,serving_quantity';
  final http.Client _http;

  Future<PackagedFood?> byBarcode(String code) async {
    final digits = code.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 6 || digits.length > 14) {
      throw ArgumentError('Invalid barcode');
    }
    final uri = Uri.parse('https://world.openfoodfacts.org/api/v2/product/$digits.json?fields=$_fields');
    final res = await _http.get(uri, headers: {'User-Agent': userAgent}).timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) return null;
    final o = jsonDecode(res.body);
    if (o is! Map || o['status'] != 1 || o['product'] is! Map) return null;
    return PackagedFood.parse(Map<String, dynamic>.from(o['product'] as Map), digits);
  }

  Future<List<PackagedFood>> search(String query) async {
    final q = query.trim();
    if (q.length < 2) return const [];
    final uri = Uri.parse(
      'https://world.openfoodfacts.org/cgi/search.pl?search_simple=1&action=process&json=1&page_size=12&fields=$_fields&search_terms=${Uri.encodeQueryComponent(q)}',
    );
    final res = await _http.get(uri, headers: {'User-Agent': userAgent}).timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) return const [];
    final o = jsonDecode(res.body);
    final products = o is Map ? o['products'] : null;
    if (products is! List) return const [];
    return [
      for (final row in products)
        if (row is Map) PackagedFood.parse(Map<String, dynamic>.from(row), null),
    ].whereType<PackagedFood>().toList();
  }
}
