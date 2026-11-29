import '../models/muscle_catalog.dart';
import 'fatigue_recalculation_service.dart';
import 'fatigue_service.dart';
import 'training_review_service.dart';
import 'weekly_report_composer.dart';

/// Adaptador entre los servicios existentes y [WeeklyReportComposer].
///
/// Solo lectura: reutiliza el [TrainingReviewCalculator] que la pantalla ya
/// ejecutó y llama a `FatigueRecalculationService.recalculate` (que lee
/// `workouts_logged` y NO persiste nada).
class WeeklyReportLoader {
  static Future<WeeklyReportData> load({
    required String athleteId,
    required String athleteName,
    required DateTime weekStart,
    required TrainingReviewCalculator calc,
  }) async {
    final input = await buildInput(
      athleteId: athleteId,
      athleteName: athleteName,
      weekStart: weekStart,
      calc: calc,
    );
    return WeeklyReportComposer.compose(input);
  }

  static Future<WeeklyReportInput> buildInput({
    required String athleteId,
    required String athleteName,
    required DateTime weekStart,
    required TrainingReviewCalculator calc,
  }) async {
    final sets = <WeeklyReportSet>[];
    for (final item in calc.exerciseLoadCompliance) {
      for (final s in item.achievedSets) {
        sets.add(
          WeeklyReportSet(
            exercise: item.name,
            weight: s.weight,
            reps: s.reps,
            rpe: s.rpe,
          ),
        );
      }
    }

    final muscleLoad = <Muscle, double>{};
    for (final entry in calc.totalLoad.entries) {
      final matches = Muscle.values.where((m) => m.name == entry.key);
      if (matches.isEmpty) continue;
      muscleLoad[matches.first] = entry.value;
    }

    final fatigue = await _fatigueAtWeekClose(
      athleteId: athleteId,
      closeAt: calc.rangeEnd,
    );

    return WeeklyReportInput(
      athleteName: athleteName,
      weekStart: weekStart,
      plannedSeries: calc.weeklyPlannedVol,
      achievedSeries: calc.weeklyAchievedVol,
      plannedDays: calc.plannedDaysCount,
      achievedDays: calc.achievedDaysCount,
      plannedKg: calc.weeklyPlannedKg,
      achievedKg: calc.weeklyAchievedKg,
      sets: sets,
      muscleLoad: muscleLoad,
      fatigue: fatigue,
    );
  }

  /// Fatiga por músculo al cierre de la semana (o a "ahora" si la semana
  /// aún no termina): estado tras el último entreno anterior al cierre, con
  /// la recuperación aplicada hasta ese instante.
  static Future<Map<Muscle, double>> _fatigueAtWeekClose({
    required String athleteId,
    required DateTime closeAt,
  }) async {
    try {
      final result = await FatigueRecalculationService.recalculate(
        uid: athleteId,
      );
      final now = DateTime.now();
      final at = closeAt.isBefore(now) ? closeAt : now;

      FatigueRecalculationStep? last;
      for (final step in result.steps) {
        if (step.isRecoveryOnly) continue;
        if (step.workoutDate.isAfter(at)) break;
        last = step;
      }
      if (last == null) return const {};

      final out = <Muscle, double>{};
      for (final entry in last.fatigueAfter.entries) {
        out[entry.key] = FatigueService.recoverToNow(
          muscle: entry.key,
          fatigue: entry.value,
          lastUpdate: last.workoutDate,
          now: at,
        );
      }
      return out;
    } catch (_) {
      // Sin fatiga el informe igual sirve: la sección sale vacía.
      return const {};
    }
  }
}
