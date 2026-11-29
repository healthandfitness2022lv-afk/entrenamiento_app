import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/report_brand.dart';
import 'weekly_report_composer.dart';

/// Formato de página del informe.
enum WeeklyReportFormat {
  /// Hoja A4 vertical (PDF para imprimir o enviar).
  a4,

  /// Tarjeta vertical 9:16 (360x640 pt) pensada para rasterizar a PNG y
  /// compartir por WhatsApp o historias.
  story,
}

/// Dibuja el informe semanal con la marca del entrenador. Un solo
/// renderizador para ambos formatos; la imagen PNG sale de rasterizar el PDF
/// de formato [WeeklyReportFormat.story].
class WeeklyReportPdfService {
  static const PdfPageFormat storyPageFormat = PdfPageFormat(360, 640);

  /// 216 dpi = 3x sobre los 72 pt/pulgada del PDF: 360x640 pt -> 1080x1920 px.
  static const double _storyDpi = 216;

  static final PdfColor _ink = PdfColor.fromHex('#0B1220');
  static final PdfColor _muted = PdfColor.fromHex('#5B6475');
  static final PdfColor _track = PdfColor.fromHex('#E5E9F2');
  static final PdfColor _surface = PdfColor.fromHex('#F6F8FC');

  static const List<String> _months = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];

  /// Genera el PDF en el [format] pedido.
  static Future<Uint8List> buildPdf({
    required WeeklyReportData data,
    required ReportBrand brand,
    WeeklyReportFormat format = WeeklyReportFormat.a4,
  }) async {
    final regular = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Montserrat-Regular.ttf'),
    );
    final bold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Montserrat-Bold.ttf'),
    );
    final theme = pw.ThemeData.withFont(base: regular, bold: bold);
    final logo = await _loadLogo(brand);

    final pdf = pw.Document(
      theme: theme,
      title: 'Informe semanal - ${data.athleteName}',
      author: brand.name,
    );

    final compact = format == WeeklyReportFormat.story;
    final accent = PdfColor.fromHex(
      ReportBrand.normalizeHex(brand.colorHex) ?? ReportBrand.defaultColorHex,
    );
    final onAccent = PdfColor.fromHex(brand.onColorHex);

    List<pw.Widget> body() => _buildBody(
      data: data,
      brand: brand,
      logo: logo,
      accent: accent,
      onAccent: onAccent,
      compact: compact,
    );

    if (compact) {
      pdf.addPage(
        pw.Page(
          pageFormat: storyPageFormat,
          margin: const pw.EdgeInsets.all(16),
          build:
              (context) => pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: body(),
              ),
        ),
      );
    } else {
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(28),
          build: (context) => body(),
        ),
      );
    }
    return pdf.save();
  }

  /// Imagen PNG (formato tarjeta vertical) rasterizando el PDF.
  static Future<Uint8List> buildPng({
    required WeeklyReportData data,
    required ReportBrand brand,
  }) async {
    final pdfBytes = await buildPdf(
      data: data,
      brand: brand,
      format: WeeklyReportFormat.story,
    );
    final raster =
        await Printing.raster(pdfBytes, pages: const [0], dpi: _storyDpi).first;
    return raster.toPng();
  }

  /// Nombre de archivo seguro, ej. `informe_semanal_Juan_Perez_2026-11-23.pdf`.
  static String fileName(WeeklyReportData data, String extension) {
    final safe = data.athleteName
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final d = data.weekStart;
    final date =
        '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
    return 'informe_semanal_${safe.isEmpty ? 'atleta' : safe}_$date.$extension';
  }

  static Future<pw.MemoryImage?> _loadLogo(ReportBrand brand) async {
    try {
      switch (brand.logoMode) {
        case BrandLogoMode.none:
          return null;
        case BrandLogoMode.appLogo:
          final bytes = await rootBundle.load('assets/logo/logo.png');
          return pw.MemoryImage(bytes.buffer.asUint8List());
        case BrandLogoMode.custom:
          final raw = brand.customLogoBase64;
          if (raw == null || raw.isEmpty) return null;
          return pw.MemoryImage(base64Decode(raw));
      }
    } catch (_) {
      // Un logo ilegible no debe impedir el informe.
      return null;
    }
  }

  // ---------------------------------------------------------------------
  // Contenido
  // ---------------------------------------------------------------------

  static List<pw.Widget> _buildBody({
    required WeeklyReportData data,
    required ReportBrand brand,
    required pw.MemoryImage? logo,
    required PdfColor accent,
    required PdfColor onAccent,
    required bool compact,
  }) {
    final gap = compact ? 8.0 : 14.0;
    final muscles = data.muscleLoad.take(compact ? 5 : 8).toList();
    final lifts = data.lifts.take(compact ? 4 : 5).toList();
    final fatigue = data.fatigue.take(compact ? 5 : 6).toList();

    return [
      _header(
        data: data,
        brand: brand,
        logo: logo,
        accent: accent,
        onAccent: onAccent,
        compact: compact,
      ),
      pw.SizedBox(height: gap),
      _kpiRow(data: data, accent: accent, compact: compact),
      pw.SizedBox(height: gap),
      _section(
        title: 'Adherencia al plan',
        accent: accent,
        compact: compact,
        children: [
          _barRow(
            label: 'Series',
            detail:
                '${_num(data.achievedSeries)} de ${_num(data.plannedSeries)}',
            pct: data.seriesAdherencePct,
            color: accent,
            compact: compact,
          ),
          _barRow(
            label: 'Días',
            detail: '${data.achievedDays} de ${data.plannedDays}',
            pct: data.daysAdherencePct,
            color: accent,
            compact: compact,
          ),
          _barRow(
            label: 'Carga (kg)',
            detail: '${_pctText(data.kgAdherencePct)} del plan',
            pct: data.kgAdherencePct,
            color: accent,
            compact: compact,
          ),
        ],
      ),
      pw.SizedBox(height: gap),
      _section(
        title: 'Carga por músculo',
        accent: accent,
        compact: compact,
        children:
            muscles.isEmpty
                ? [_emptyNote('Sin carga registrada esta semana.')]
                : muscles
                    .map(
                      (m) => _barRow(
                        label: m.muscle,
                        detail: _pctText(m.percent),
                        pct: m.percent,
                        color: accent,
                        compact: compact,
                      ),
                    )
                    .toList(),
      ),
      pw.SizedBox(height: gap),
      _section(
        title: 'RM estimados destacados',
        accent: accent,
        compact: compact,
        children:
            lifts.isEmpty
                ? [_emptyNote('Sin series con peso para estimar RM.')]
                : lifts.map((l) => _liftRow(l, compact)).toList(),
      ),
      pw.SizedBox(height: gap),
      _section(
        title: 'Fatiga por músculo al cierre',
        accent: accent,
        compact: compact,
        children:
            fatigue.isEmpty
                ? [_emptyNote('Sin fatiga relevante al cierre de la semana.')]
                : fatigue
                    .map(
                      (f) => _barRow(
                        label: f.muscle,
                        detail: '${f.level} (${f.value.round()}%)',
                        pct: f.value,
                        color: _fatigueColor(f.value),
                        compact: compact,
                      ),
                    )
                    .toList(),
      ),
      pw.SizedBox(height: gap),
      pw.Text(
        brand.name.isEmpty
            ? 'Informe semanal'
            : 'Informe preparado por ${brand.name}',
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(fontSize: compact ? 7 : 9, color: _muted),
      ),
    ];
  }

  static pw.Widget _header({
    required WeeklyReportData data,
    required ReportBrand brand,
    required pw.MemoryImage? logo,
    required PdfColor accent,
    required PdfColor onAccent,
    required bool compact,
  }) {
    final size = compact ? 34.0 : 46.0;
    return pw.Container(
      padding: pw.EdgeInsets.all(compact ? 12 : 18),
      decoration: pw.BoxDecoration(
        color: accent,
        borderRadius: pw.BorderRadius.circular(12),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          if (logo != null) ...[
            pw.Container(
              width: size,
              height: size,
              padding: const pw.EdgeInsets.all(3),
              decoration: pw.BoxDecoration(
                color: PdfColors.white,
                borderRadius: pw.BorderRadius.circular(size / 2),
              ),
              child: pw.Image(logo, fit: pw.BoxFit.contain),
            ),
            pw.SizedBox(width: compact ? 8 : 12),
          ],
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  brand.name.isEmpty ? 'Informe semanal' : brand.name,
                  maxLines: 2,
                  style: pw.TextStyle(
                    fontSize: compact ? 13 : 18,
                    fontWeight: pw.FontWeight.bold,
                    color: onAccent,
                  ),
                ),
                if (brand.name.isNotEmpty)
                  pw.Text(
                    'Informe semanal',
                    style: pw.TextStyle(
                      fontSize: compact ? 8 : 10,
                      color: onAccent,
                    ),
                  ),
              ],
            ),
          ),
          const pw.SizedBox(width: 8),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                data.athleteName.length > 28
                    ? '${data.athleteName.substring(0, 27)}...'
                    : data.athleteName,
                maxLines: 1,
                style: pw.TextStyle(
                  fontSize: compact ? 10 : 13,
                  fontWeight: pw.FontWeight.bold,
                  color: onAccent,
                ),
              ),
              pw.Text(
                _range(data.weekStart, data.weekEnd),
                style: pw.TextStyle(
                  fontSize: compact ? 8 : 10,
                  color: onAccent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _kpiRow({
    required WeeklyReportData data,
    required PdfColor accent,
    required bool compact,
  }) {
    final items = <MapEntry<String, String>>[
      MapEntry('Series', '${data.totalSets}'),
      MapEntry('Tonelaje', '${_int(data.totalKg)} kg'),
      MapEntry('Días', '${data.achievedDays}/${data.plannedDays}'),
      MapEntry(
        'RPE medio',
        data.avgRpe == null ? '-' : data.avgRpe!.toStringAsFixed(1),
      ),
    ];
    return pw.Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) pw.SizedBox(width: compact ? 6 : 10),
          pw.Expanded(
            child: pw.Container(
              padding: pw.EdgeInsets.symmetric(
                vertical: compact ? 8 : 12,
                horizontal: 6,
              ),
              decoration: pw.BoxDecoration(
                color: _surface,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                children: [
                  pw.Text(
                    items[i].value,
                    style: pw.TextStyle(
                      fontSize: compact ? 12 : 16,
                      fontWeight: pw.FontWeight.bold,
                      color: accent,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    items[i].key,
                    style: pw.TextStyle(
                      fontSize: compact ? 7 : 9,
                      color: _muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  static pw.Widget _section({
    required String title,
    required PdfColor accent,
    required bool compact,
    required List<pw.Widget> children,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Row(
          children: [
            pw.Container(width: 4, height: compact ? 10 : 13, color: accent),
            pw.SizedBox(width: 6),
            pw.Text(
              title,
              style: pw.TextStyle(
                fontSize: compact ? 10 : 12,
                fontWeight: pw.FontWeight.bold,
                color: _ink,
              ),
            ),
          ],
        ),
        pw.SizedBox(height: compact ? 5 : 8),
        ...children,
      ],
    );
  }

  /// Fila con etiqueta, detalle y barra de progreso (la barra se recorta a
  /// 0-100 aunque el valor lo supere).
  static pw.Widget _barRow({
    required String label,
    required String detail,
    required double pct,
    required PdfColor color,
    required bool compact,
  }) {
    const barWidth = 120.0;
    final fill = (pct.clamp(0.0, 100.0)) / 100 * barWidth;
    return pw.Padding(
      padding: pw.EdgeInsets.only(bottom: compact ? 3 : 5),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Expanded(
            flex: 5,
            child: pw.Text(
              label,
              maxLines: 1,
              style: pw.TextStyle(fontSize: compact ? 8 : 10, color: _ink),
            ),
          ),
          pw.SizedBox(
            width: barWidth,
            height: compact ? 5 : 6,
            child: pw.Stack(
              children: [
                pw.Container(
                  width: barWidth,
                  height: compact ? 5 : 6,
                  decoration: pw.BoxDecoration(
                    color: _track,
                    borderRadius: pw.BorderRadius.circular(3),
                  ),
                ),
                pw.Container(
                  width: fill,
                  height: compact ? 5 : 6,
                  decoration: pw.BoxDecoration(
                    color: color,
                    borderRadius: pw.BorderRadius.circular(3),
                  ),
                ),
              ],
            ),
          ),
          const pw.SizedBox(width: 8),
          pw.SizedBox(
            width: compact ? 62 : 80,
            child: pw.Text(
              detail,
              maxLines: 1,
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(fontSize: compact ? 7 : 9, color: _muted),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _liftRow(WeeklyLift lift, bool compact) {
    return pw.Padding(
      padding: pw.EdgeInsets.only(bottom: compact ? 3 : 5),
      child: pw.Row(
        children: [
          pw.Expanded(
            child: pw.Text(
              lift.exercise,
              maxLines: 1,
              style: pw.TextStyle(fontSize: compact ? 8 : 10, color: _ink),
            ),
          ),
          const pw.SizedBox(width: 8),
          pw.Text(
            '${_num(lift.bestWeight)} kg x ${lift.bestReps}',
            style: pw.TextStyle(fontSize: compact ? 7 : 9, color: _muted),
          ),
          pw.SizedBox(width: 10),
          pw.Text(
            'RM ${_num(lift.estimated1RM)} kg',
            style: pw.TextStyle(
              fontSize: compact ? 8 : 10,
              fontWeight: pw.FontWeight.bold,
              color: _ink,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _emptyNote(String text) {
    return pw.Text(text, style: pw.TextStyle(fontSize: 9, color: _muted));
  }

  static PdfColor _fatigueColor(double value) {
    if (value < 35) return PdfColor.fromHex('#16A34A');
    if (value < 65) return PdfColor.fromHex('#F59E0B');
    return PdfColor.fromHex('#DC2626');
  }

  // ---------------------------------------------------------------------
  // Formato de números y fechas (es-CL, sin depender de intl inicializado)
  // ---------------------------------------------------------------------

  static String _range(DateTime start, DateTime end) {
    return '${start.day} ${_months[start.month - 1]} al '
        '${end.day} ${_months[end.month - 1]} ${end.year}';
  }

  /// Entero con separador de miles con punto: 12345 -> "12.345".
  static String _int(double value) {
    final digits = value.round().abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }
    return value.round() < 0 ? '-$buffer' : buffer.toString();
  }

  /// Número con hasta un decimal (coma decimal): 82.5 -> "82,5", 80.0 -> "80".
  static String _num(double value) {
    final rounded = (value * 10).round() / 10;
    if (rounded == rounded.roundToDouble()) return rounded.round().toString();
    return rounded.toStringAsFixed(1).replaceAll('.', ',');
  }

  static String _pctText(double pct) => '${pct.round()}%';
}
