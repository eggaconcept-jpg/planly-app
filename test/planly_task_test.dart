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
