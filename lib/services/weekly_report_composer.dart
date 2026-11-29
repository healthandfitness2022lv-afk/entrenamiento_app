import '../models/muscle_catalog.dart';
import 'workout_rm_service.dart';

// Composición pura del informe semanal (sin Firestore ni Flutter): recibe
// datos primitivos ya leídos por `WeeklyReportLoader` y devuelve lo que
// necesita el PDF. Así se puede testear sin red.

/// Una serie realmente ejecutada.
class WeeklyReportSet {
  final String exercise;
  final double weight;
  final double reps;
  final double? rpe;

  const WeeklyReportSet({
    required this.exercise,
    required this.weight,
    required this.reps,
    this.rpe,
  });
}

/// Entrada de la composición.
class WeeklyReportInput {
  final String athleteName;

  /// Lunes de la semana (la hora se ignora).
  final DateTime weekStart;

  final double plannedSeries;
  final double achievedSeries;
  final int plannedDays;
  final int achievedDays;
  final double plannedKg;
  final double achievedKg;

  final List<WeeklyReportSet> sets;

  /// Carga acumulada de la semana por músculo.
  final Map<Muscle, double> muscleLoad;

  /// Fatiga (0 a 100) por músculo al cierre de la semana.
  final Map<Muscle, double> fatigue;

  const WeeklyReportInput({
    required this.athleteName,
    required this.weekStart,
    this.plannedSeries = 0,
    this.achievedSeries = 0,
    this.plannedDays = 0,
    this.achievedDays = 0,
    this.plannedKg = 0,
    this.achievedKg = 0,
    this.sets = const [],
    this.muscleLoad = const {},
    this.fatigue = const {},
  });
}

/// Ejercicio destacado: mejor RM estimado (Epley) de la semana.
class WeeklyLift {
  final String exercise;
  final double bestWeight;
  final int bestReps;
  final double estimated1RM;

  const WeeklyLift({
    required this.exercise,
    required this.bestWeight,
    required this.bestReps,
    required this.estimated1RM,
  });
}

/// Participación de un músculo en la carga semanal.
class WeeklyMuscleShare {
  final String muscle;
  final double percent;

  const WeeklyMuscleShare({required this.muscle, required this.percent});
}

/// Fatiga de un músculo al cierre de la semana.
class WeeklyFatigueItem {
  final String muscle;

  /// 0 a 100.
  final double value;

  /// "Baja", "Media" o "Alta".
  final String level;

  const WeeklyFatigueItem({
    required this.muscle,
    required this.value,
    required this.level,
  });
}

/// Resultado listo para dibujar.
class WeeklyReportData {
  final String athleteName;
  final DateTime weekStart;
  final DateTime weekEnd;

  /// Porcentajes de adherencia (0 si no había nada planificado). No se
  /// recortan a 100: superar el plan se refleja como más de 100.
  final double seriesAdherencePct;
  final double daysAdherencePct;
  final double kgAdherencePct;

  final int plannedDays;
  final int achievedDays;
  final double plannedSeries;
  final double achievedSeries;

  /// Series ejecutadas con peso y repeticiones registradas.
  final int totalSets;

  /// Tonelaje: suma de peso x repeticiones.
  final double totalKg;

  /// RPE promedio de las series con RPE; null si ninguna lo tiene.
  final double? avgRpe;

  final List<WeeklyMuscleShare> muscleLoad;
  final List<WeeklyLift> lifts;
  final List<WeeklyFatigueItem> fatigue;

  const WeeklyReportData({
    required this.athleteName,
    required this.weekStart,
    required this.weekEnd,
    required this.seriesAdherencePct,
    required this.daysAdherencePct,
    required this.kgAdherencePct,
    required this.plannedDays,
    required this.achievedDays,
    required this.plannedSeries,
    required this.achievedSeries,
    required this.totalSets,
    required this.totalKg,
    required this.avgRpe,
    required this.muscleLoad,
    required this.lifts,
    required this.fatigue,
  });

  /// Semana sin entrenamientos registrados ni planificados.
  bool get isEmpty =>
      totalSets == 0 && plannedDays == 0 && plannedSeries == 0;
}

class WeeklyReportComposer {
  static const int maxMuscles = 8;
  static const int maxLifts = 5;
  static const int maxFatigue = 6;

  /// Por debajo de este valor un músculo no se informa como fatigado.
  static const double fatigueMin = 5;

  /// Sobre 12 repeticiones Epley deja de ser confiable: esas series no
  /// entran a los RM destacados.
  static const int maxRepsForRm = 12;

  static WeeklyReportData compose(WeeklyReportInput input) {
    final start = DateTime(
      input.weekStart.year,
      input.weekStart.month,
      input.weekStart.day,
    );
    final end = DateTime(start.year, start.month, start.day + 6);

    // Series válidas: con repeticiones registradas.
    final valid = input.sets.where((s) => s.reps > 0 && s.weight >= 0).toList();
    final totalKg = valid.fold<double>(0, (t, s) => t + s.weight * s.reps);

    final rpes = valid
        .where((s) => s.rpe != null && s.rpe! > 0)
        .map((s) => s.rpe!)
        .toList();
    final avgRpe =
        rpes.isEmpty ? null : rpes.reduce((a, b) => a + b) / rpes.length;

    return WeeklyReportData(
      athleteName: input.athleteName,
      weekStart: start,
      weekEnd: end,
      seriesAdherencePct: _pct(input.achievedSeries, input.plannedSeries),
      daysAdherencePct: _pct(
        input.achievedDays.toDouble(),
        input.plannedDays.toDouble(),
      ),
      kgAdherencePct: _pct(input.achievedKg, input.plannedKg),
      plannedDays: input.plannedDays,
      achievedDays: input.achievedDays,
      plannedSeries: input.plannedSeries,
      achievedSeries: input.achievedSeries,
      totalSets: valid.length,
      totalKg: totalKg,
      avgRpe: avgRpe,
      muscleLoad: _muscleShares(input.muscleLoad),
      lifts: _topLifts(valid),
      fatigue: _fatigueItems(input.fatigue),
    );
  }

  static double _pct(double achieved, double planned) {
    if (planned <= 0) return 0;
    return achieved / planned * 100;
  }

  static List<WeeklyMuscleShare> _muscleShares(Map<Muscle, double> load) {
    final entries = load.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = entries.fold<double>(0, (t, e) => t + e.value);
    if (total <= 0) return const [];
    return entries
        .take(maxMuscles)
        .map(
          (e) => WeeklyMuscleShare(
            muscle: e.key.label,
            percent: e.value / total * 100,
          ),
        )
        .toList();
  }

  static List<WeeklyLift> _topLifts(List<WeeklyReportSet> sets) {
    final best = <String, WeeklyLift>{};
    for (final s in sets) {
      final reps = s.reps.round();
      if (s.weight <= 0 || reps < 1 || reps > maxRepsForRm) continue;
      final name = s.exercise.trim();
      if (name.isEmpty) continue;
      final key = name.toLowerCase();
      final rm = WorkoutRMService.estimate1RM(weight: s.weight, reps: reps);
      final current = best[key];
      if (current == null || rm > current.estimated1RM) {
        best[key] = WeeklyLift(
          exercise: name,
          bestWeight: s.weight,
          bestReps: reps,
          estimated1RM: rm,
        );
      }
    }
    final list = best.values.toList()
      ..sort((a, b) => b.estimated1RM.compareTo(a.estimated1RM));
    return list.take(maxLifts).toList();
  }

  static List<WeeklyFatigueItem> _fatigueItems(Map<Muscle, double> fatigue) {
    final entries = fatigue.entries.where((e) => e.value >= fatigueMin).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries
        .take(maxFatigue)
        .map(
          (e) => WeeklyFatigueItem(
            muscle: e.key.label,
            value: e.value.clamp(0.0, 100.0),
            level: fatigueLevel(e.value),
          ),
        )
        .toList();
  }

  /// "Baja" bajo 35, "Media" bajo 65, "Alta" desde 65.
  static String fatigueLevel(double value) {
    if (value < 35) return 'Baja';
    if (value < 65) return 'Media';
    return 'Alta';
  }
}
