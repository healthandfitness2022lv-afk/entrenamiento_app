import 'package:entrenamiento_app/models/muscle_catalog.dart';
import 'package:entrenamiento_app/services/weekly_report_composer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final monday = DateTime(2026, 11, 23, 15, 30);

  WeeklyReportInput input({
    List<WeeklyReportSet> sets = const [],
    Map<Muscle, double> muscleLoad = const {},
    Map<Muscle, double> fatigue = const {},
    double plannedSeries = 0,
    double achievedSeries = 0,
    int plannedDays = 0,
    int achievedDays = 0,
    double plannedKg = 0,
    double achievedKg = 0,
  }) {
    return WeeklyReportInput(
      athleteName: 'Camila Rojas',
      weekStart: monday,
      plannedSeries: plannedSeries,
      achievedSeries: achievedSeries,
      plannedDays: plannedDays,
      achievedDays: achievedDays,
      plannedKg: plannedKg,
      achievedKg: achievedKg,
      sets: sets,
      muscleLoad: muscleLoad,
      fatigue: fatigue,
    );
  }

  test('semana vacía: todo en cero y isEmpty', () {
    final data = WeeklyReportComposer.compose(input());
    expect(data.isEmpty, isTrue);
    expect(data.seriesAdherencePct, 0);
    expect(data.daysAdherencePct, 0);
    expect(data.kgAdherencePct, 0);
    expect(data.totalSets, 0);
    expect(data.totalKg, 0);
    expect(data.avgRpe, isNull);
    expect(data.muscleLoad, isEmpty);
    expect(data.lifts, isEmpty);
    expect(data.fatigue, isEmpty);
  });

  test('fechas: lunes normalizado y domingo seis días después', () {
    final data = WeeklyReportComposer.compose(input());
    expect(data.weekStart, DateTime(2026, 11, 23));
    expect(data.weekEnd, DateTime(2026, 11, 29));
  });

  test('adherencia: porcentajes y sin recortar sobre 100', () {
    final data = WeeklyReportComposer.compose(
      input(
        plannedSeries: 20,
        achievedSeries: 15,
        plannedDays: 4,
        achievedDays: 3,
        plannedKg: 1000,
        achievedKg: 1200,
      ),
    );
    expect(data.seriesAdherencePct, closeTo(75, 1e-9));
    expect(data.daysAdherencePct, closeTo(75, 1e-9));
    expect(data.kgAdherencePct, closeTo(120, 1e-9));
    expect(data.isEmpty, isFalse);
  });

  test('series, tonelaje y RPE promedio ignoran series sin reps o sin RPE', () {
    final data = WeeklyReportComposer.compose(
      input(
        sets: const [
          WeeklyReportSet(exercise: 'Sentadilla', weight: 100, reps: 5, rpe: 8),
          WeeklyReportSet(exercise: 'Sentadilla', weight: 100, reps: 5, rpe: 9),
          WeeklyReportSet(exercise: 'Sentadilla', weight: 60, reps: 0, rpe: 5),
          WeeklyReportSet(exercise: 'Press', weight: 50, reps: 10),
        ],
      ),
    );
    expect(data.totalSets, 3);
    expect(data.totalKg, 100 * 5 + 100 * 5 + 50 * 10);
    // La serie sin reps se descarta completa; el Press no tiene RPE.
    expect(data.avgRpe, closeTo(8.5, 1e-9));
  });

  test('RM destacados: mejor Epley por ejercicio, orden y tope de 5', () {
    final sets = <WeeklyReportSet>[
      const WeeklyReportSet(exercise: 'Sentadilla', weight: 100, reps: 5),
      const WeeklyReportSet(exercise: 'sentadilla ', weight: 110, reps: 3),
      const WeeklyReportSet(exercise: 'Press', weight: 60, reps: 8),
      // Sobre 12 reps no entra a RM.
      const WeeklyReportSet(exercise: 'Curl', weight: 20, reps: 15),
      // Sin peso (peso corporal) no entra a RM.
      const WeeklyReportSet(exercise: 'Dominadas', weight: 0, reps: 8),
      for (var i = 1; i <= 6; i++)
        WeeklyReportSet(exercise: 'Extra $i', weight: 10.0 * i, reps: 5),
    ];
    final data = WeeklyReportComposer.compose(input(sets: sets));

    expect(data.lifts.length, 5);
    final squat = data.lifts.firstWhere(
      (l) => l.exercise.toLowerCase().startsWith('sentadilla'),
    );
    // Epley: 100 x 5 da 116,67 y 110 x 3 da 121: gana la de 110 x 3.
    expect(squat.bestWeight, 110);
    expect(squat.bestReps, 3);
    expect(squat.estimated1RM, closeTo(121, 1e-9));
    expect(data.lifts.any((l) => l.exercise == 'Curl'), isFalse);
    expect(data.lifts.any((l) => l.exercise == 'Dominadas'), isFalse);
    for (var i = 1; i < data.lifts.length; i++) {
      expect(
        data.lifts[i - 1].estimated1RM >= data.lifts[i].estimated1RM,
        isTrue,
      );
    }
  });

  test('carga por músculo: porcentajes ordenados que suman 100', () {
    final data = WeeklyReportComposer.compose(
      input(
        muscleLoad: {
          Muscle.quads: 60,
          Muscle.chest: 30,
          Muscle.biceps: 10,
          Muscle.lats: 0,
        },
      ),
    );
    expect(data.muscleLoad.map((m) => m.muscle), [
      Muscle.quads.label,
      Muscle.chest.label,
      Muscle.biceps.label,
    ]);
    expect(data.muscleLoad.first.percent, closeTo(60, 1e-9));
    final sum = data.muscleLoad.fold<double>(0, (t, m) => t + m.percent);
    expect(sum, closeTo(100, 1e-9));
  });

  test('carga por músculo: tope de 8 músculos', () {
    final load = {
      for (final m in Muscle.values.take(12)) m: 1.0 + m.index,
    };
    final data = WeeklyReportComposer.compose(input(muscleLoad: load));
    expect(data.muscleLoad.length, WeeklyReportComposer.maxMuscles);
  });

  test('fatiga: filtra bajo 5, ordena, clasifica y limita a 6', () {
    final data = WeeklyReportComposer.compose(
      input(
        fatigue: {
          Muscle.quads: 80,
          Muscle.chest: 50,
          Muscle.biceps: 20,
          Muscle.triceps: 4.9,
          Muscle.lats: 120,
        },
      ),
    );
    expect(data.fatigue.map((f) => f.muscle), [
      Muscle.lats.label,
      Muscle.quads.label,
      Muscle.chest.label,
      Muscle.biceps.label,
    ]);
    // El valor se acota a 100.
    expect(data.fatigue.first.value, 100);
    expect(data.fatigue.map((f) => f.level), ['Alta', 'Alta', 'Media', 'Baja']);

    final many = WeeklyReportComposer.compose(
      input(fatigue: {for (final m in Muscle.values.take(10)) m: 50.0}),
    );
    expect(many.fatigue.length, WeeklyReportComposer.maxFatigue);
  });

  test('fatigueLevel: bordes 35 y 65', () {
    expect(WeeklyReportComposer.fatigueLevel(34.9), 'Baja');
    expect(WeeklyReportComposer.fatigueLevel(35), 'Media');
    expect(WeeklyReportComposer.fatigueLevel(64.9), 'Media');
    expect(WeeklyReportComposer.fatigueLevel(65), 'Alta');
  });
}
