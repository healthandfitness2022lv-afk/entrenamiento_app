import 'dart:math' as math;

/// Cómo se muestra el logo en el informe semanal.
///
/// - [none]: sin logo, solo el nombre del entrenador.
/// - [appLogo]: el logo de la app (`assets/logo/logo.png`).
/// - [custom]: logo propio del entrenador (bytes en base64). La UI para subirlo
///   está pendiente de la aprobación de ADR-004 (requiere `image_picker`).
enum BrandLogoMode { none, appLogo, custom }

/// Marca del entrenador para el informe semanal. Se guarda solo en el
/// dispositivo (`shared_preferences`), nunca en Firestore.
class ReportBrand {
  static const String defaultColorHex = '#2563EB';

  /// Nombre del entrenador / gimnasio. Puede quedar vacío.
  final String name;

  /// Color principal en formato `#RRGGBB` (mayúsculas).
  final String colorHex;

  final BrandLogoMode logoMode;

  /// Logo propio en base64 (solo se usa con [BrandLogoMode.custom]).
  final String? customLogoBase64;

  const ReportBrand({
    this.name = '',
    this.colorHex = defaultColorHex,
    this.logoMode = BrandLogoMode.appLogo,
    this.customLogoBase64,
  });

  /// Marca por defecto: sin nombre, azul y logo de la app.
  static const ReportBrand defaults = ReportBrand();

  ReportBrand copyWith({
    String? name,
    String? colorHex,
    BrandLogoMode? logoMode,
    String? customLogoBase64,
  }) {
    return ReportBrand(
      name: name ?? this.name,
      colorHex: colorHex ?? this.colorHex,
      logoMode: logoMode ?? this.logoMode,
      customLogoBase64: customLogoBase64 ?? this.customLogoBase64,
    );
  }

  /// Normaliza un color escrito por el usuario a `#RRGGBB` en mayúsculas.
  /// Acepta `#abc`, `abc`, `#aabbcc` y `aabbcc`. Devuelve null si no es válido.
  static String? normalizeHex(String? input) {
    if (input == null) return null;
    var value = input.trim();
    if (value.startsWith('#')) value = value.substring(1);
    if (!RegExp(r'^[0-9a-fA-F]+$').hasMatch(value)) return null;
    if (value.length == 3) {
      value = value.split('').map((c) => '$c$c').join();
    }
    if (value.length != 6) return null;
    return '#${value.toUpperCase()}';
  }

  /// Color de texto legible sobre [colorHex]: blanco u oscuro según la
  /// luminancia relativa del fondo.
  String get onColorHex {
    final hex = normalizeHex(colorHex) ?? defaultColorHex;
    final r = int.parse(hex.substring(1, 3), radix: 16) / 255.0;
    final g = int.parse(hex.substring(3, 5), radix: 16) / 255.0;
    final b = int.parse(hex.substring(5, 7), radix: 16) / 255.0;
    final luminance =
        0.2126 * _linear(r) + 0.7152 * _linear(g) + 0.0722 * _linear(b);
    return luminance > 0.4 ? '#0B1220' : '#FFFFFF';
  }

  static double _linear(double c) {
    return c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'colorHex': colorHex,
    'logoMode': logoMode.name,
    if (customLogoBase64 != null) 'customLogoBase64': customLogoBase64,
  };

  /// Lectura tolerante: cualquier campo faltante o inválido cae al valor por
  /// defecto (un JSON corrupto nunca debe romper la pantalla del informe).
  factory ReportBrand.fromJson(Object? json) {
    if (json is! Map) return defaults;
    final rawName = json['name'];
    final rawColor = json['colorHex'];
    final mode = BrandLogoMode.values.where((m) => m.name == json['logoMode']);
    final rawLogo = json['customLogoBase64'];
    final logo = rawLogo is String && rawLogo.isNotEmpty ? rawLogo : null;
    var logoMode = mode.isEmpty ? BrandLogoMode.appLogo : mode.first;
    // Un logo propio sin datos no se puede dibujar: vuelve al logo de la app.
    if (logoMode == BrandLogoMode.custom && logo == null) {
      logoMode = BrandLogoMode.appLogo;
    }
    return ReportBrand(
      name: rawName is String ? rawName.trim() : '',
      colorHex: normalizeHex(rawColor is String ? rawColor : null) ??
          defaultColorHex,
      logoMode: logoMode,
      customLogoBase64: logo,
    );
  }
}
