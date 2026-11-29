import 'dart:convert';

import 'package:entrenamiento_app/models/muscle_catalog.dart';
import 'package:entrenamiento_app/models/report_brand.dart';
import 'package:entrenamiento_app/services/weekly_report_composer.dart';
import 'package:entrenamiento_app/services/weekly_report_pdf_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  WeeklyReportData sample() {
    return WeeklyReportComposer.compose(
      WeeklyReportInput(
        athleteName: 'Héctor Álvarez',
        weekStart: DateTime(2026, 11, 23),
        plannedSeries: 24,
        achievedSeries: 20,
        plannedDays: 4,
        achievedDays: 3,
        plannedKg: 12000,
        achievedKg: 10400,
        sets: const [
          WeeklyReportSet(
            exercise: 'Press De Pecho - Barra en banco plano',
            weight: 80,
            reps: 5,
            rpe: 8,
          ),
          WeeklyReportSet(exercise: 'Sentadilla', weight: 120, reps: 3, rpe: 9),
        ],
        muscleLoad: {Muscle.chest: 50, Muscle.quads: 80, Muscle.triceps: 20},
        fatigue: {Muscle.quads: 70, Muscle.chest: 40},
      ),
    );
  }

  bool isPdf(List<int> bytes) =>
      bytes.length > 4 && utf8.decode(bytes.sublist(0, 4)) == '%PDF';

  test('PDF A4 con marca por defecto se genera', () async {
    final bytes = await WeeklyReportPdfService.buildPdf(
      data: sample(),
      brand: ReportBrand.defaults,
    );
    expect(isPdf(bytes), isTrue);
  });

  test('PDF formato tarjeta con marca completa se genera', () async {
    final bytes = await WeeklyReportPdfService.buildPdf(
      data: sample(),
      brand: const ReportBrand(
        name: 'Gimnasio Norte',
        colorHex: '#F59E0B',
        logoMode: BrandLogoMode.none,
      ),
      format: WeeklyReportFormat.story,
    );
    expect(isPdf(bytes), isTrue);
  });

  test('semana vacía y logo propio ilegible no impiden el PDF', () async {
    final empty = WeeklyReportComposer.compose(
      WeeklyReportInput(
        athleteName: 'Sin datos',
        weekStart: DateTime(2026, 11, 23),
      ),
    );
    final bytes = await WeeklyReportPdfService.buildPdf(
      data: empty,
      brand: const ReportBrand(
        name: 'Coach',
        logoMode: BrandLogoMode.custom,
        customLogoBase64: 'esto-no-es-base64!!',
      ),
    );
    expect(isPdf(bytes), isTrue);
  });

  test('fileName: nombre seguro con la fecha de la semana', () {
    expect(
      WeeklyReportPdfService.fileName(sample(), 'pdf'),
      'informe_semanal_H_ctor_lvarez_2026-11-23.pdf',
    );
  });
}
