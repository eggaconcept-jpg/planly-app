import 'package:flutter_test/flutter_test.dart';
import 'package:worklio/models/planly_task.dart';

void main() {
  group('PlanlyTask', () {
    test('serializes and restores task data', () {
      final createdAt = DateTime.utc(2026, 12, 6, 9);
      final dueAt = DateTime.utc(2026, 12, 7, 14);
      final reminderAt = DateTime.utc(2026, 12, 7, 9);
      final task = PlanlyTask(
        id: 7,
        title: 'Prepare weekly plan',
        isDone: true,
        createdAt: createdAt,
        dueAt: dueAt,
        reminderAt: reminderAt,
      );

      final restored = PlanlyTask.fromMap(task.toMap());

      expect(restored.id, 7);
      expect(restored.title, 'Prepare weekly plan');
      expect(restored.isDone, isTrue);
      expect(restored.createdAt, createdAt);
      expect(restored.dueAt, dueAt);
      expect(restored.reminderAt, reminderAt);
    });

    test('stores completion independently for each scheduled date', () {
      final day7 = DateTime.utc(2026, 12, 7);
      final day8 = DateTime.utc(2026, 12, 8);
      final day9 = DateTime.utc(2026, 12, 9);
      final task = PlanlyTask(
        id: 8,
        title: 'Prepare weekly plan',
        createdAt: DateTime.utc(2026, 12, 6),
        dueDates: [day7, day8, day9],
        completedDates: [day7],
      );

      final restored = PlanlyTask.fromMap(task.toMap());

      expect(restored.isScheduledDateDone(day7), isTrue);
      expect(restored.isScheduledDateDone(day8), isFalse);
      expect(restored.isScheduledDateDone(day9), isFalse);
    });

    test('serializes task creator and per-day completion participant', () {
      final task = PlanlyTask(
        id: 9,
        title: 'Prepare weekly plan',
        createdAt: DateTime.utc(2026, 12, 6),
        createdBy: 'Adina',
        completedByDates: const {'2026-12-07': 'Adina'},
      );

      final restored = PlanlyTask.fromMap(task.toMap());

      expect(restored.createdBy, 'Adina');
      expect(restored.completedByDates['2026-12-07'], 'Adina');
    });
    test('copyWith updates completion state without changing title', () {
      final task = PlanlyTask(
        title: 'Call the team',
        createdAt: DateTime.utc(2026, 12, 6),
      );

      final updated = task.copyWith(isDone: true);

      expect(updated.title, 'Call the team');
      expect(updated.isDone, isTrue);
      expect(updated.createdAt, task.createdAt);
    });
  });
}
