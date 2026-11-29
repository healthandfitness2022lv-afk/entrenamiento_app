import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/report_brand.dart';

/// Guarda la marca del entrenador solo en el dispositivo (sin Firestore).
class ReportBrandService {
  static const String prefsKey = 'report_brand_v1';

  /// Serializa la marca a JSON (puro, testeable).
  static String encode(ReportBrand brand) => jsonEncode(brand.toJson());

  /// Lee la marca desde JSON. Cualquier dato nulo o corrupto devuelve la marca
  /// por defecto.
  static ReportBrand decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return ReportBrand.defaults;
    try {
      return ReportBrand.fromJson(jsonDecode(raw));
    } catch (_) {
      return ReportBrand.defaults;
    }
  }

  static Future<ReportBrand> load() async {
    final prefs = await SharedPreferences.getInstance();
    return decode(prefs.getString(prefsKey));
  }

  static Future<void> save(ReportBrand brand) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prefsKey, encode(brand));
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(prefsKey);
  }
}
