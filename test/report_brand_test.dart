import 'package:entrenamiento_app/models/report_brand.dart';
import 'package:entrenamiento_app/services/report_brand_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('normalizeHex', () {
    test('acepta formatos válidos', () {
      expect(ReportBrand.normalizeHex('#2563eb'), '#2563EB');
      expect(ReportBrand.normalizeHex('2563eb'), '#2563EB');
      expect(ReportBrand.normalizeHex(' #abc '), '#AABBCC');
      expect(ReportBrand.normalizeHex('FFF'), '#FFFFFF');
    });

    test('rechaza formatos inválidos', () {
      expect(ReportBrand.normalizeHex(null), isNull);
      expect(ReportBrand.normalizeHex(''), isNull);
      expect(ReportBrand.normalizeHex('#12345'), isNull);
      expect(ReportBrand.normalizeHex('#GGGGGG'), isNull);
      expect(ReportBrand.normalizeHex('#2563EB00'), isNull);
    });
  });

  group('onColorHex', () {
    test('texto blanco sobre fondos oscuros', () {
      expect(const ReportBrand(colorHex: '#0B1220').onColorHex, '#FFFFFF');
      expect(const ReportBrand(colorHex: '#2563EB').onColorHex, '#FFFFFF');
    });

    test('texto oscuro sobre fondos claros', () {
      expect(const ReportBrand(colorHex: '#FFFFFF').onColorHex, '#0B1220');
      expect(const ReportBrand(colorHex: '#F59E0B').onColorHex, '#0B1220');
    });
  });

  group('fromJson', () {
    test('valores por defecto', () {
      final brand = ReportBrand.fromJson(null);
      expect(brand.name, '');
      expect(brand.colorHex, '#2563EB');
      expect(brand.logoMode, BrandLogoMode.appLogo);
      expect(brand.customLogoBase64, isNull);
    });

    test('tolera tipos y valores inválidos', () {
      final brand = ReportBrand.fromJson({
        'name': 42,
        'colorHex': 'rojo',
        'logoMode': 'otra',
      });
      expect(brand.name, '');
      expect(brand.colorHex, '#2563EB');
      expect(brand.logoMode, BrandLogoMode.appLogo);
    });

    test('logo propio sin datos vuelve al logo de la app', () {
      final brand = ReportBrand.fromJson({'logoMode': 'custom'});
      expect(brand.logoMode, BrandLogoMode.appLogo);
    });

    test('ida y vuelta conserva los datos', () {
      const original = ReportBrand(
        name: 'Gym Norte',
        colorHex: '#16A34A',
        logoMode: BrandLogoMode.custom,
        customLogoBase64: 'AAAA',
      );
      final copy = ReportBrand.fromJson(original.toJson());
      expect(copy.name, 'Gym Norte');
      expect(copy.colorHex, '#16A34A');
      expect(copy.logoMode, BrandLogoMode.custom);
      expect(copy.customLogoBase64, 'AAAA');
    });
  });

  group('ReportBrandService encode/decode', () {
    test('ida y vuelta', () {
      const brand = ReportBrand(
        name: 'Coach Pepe',
        colorHex: '#7C3AED',
        logoMode: BrandLogoMode.none,
      );
      final decoded = ReportBrandService.decode(ReportBrandService.encode(brand));
      expect(decoded.name, 'Coach Pepe');
      expect(decoded.colorHex, '#7C3AED');
      expect(decoded.logoMode, BrandLogoMode.none);
    });

    test('nulo, vacío o corrupto devuelve valores por defecto', () {
      for (final raw in [null, '', '   ', '{no es json', '[1,2]', '"texto"']) {
        final brand = ReportBrandService.decode(raw);
        expect(brand.colorHex, '#2563EB', reason: 'raw=$raw');
        expect(brand.logoMode, BrandLogoMode.appLogo, reason: 'raw=$raw');
      }
    });
  });
}
