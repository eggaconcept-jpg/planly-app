import 'package:flutter_test/flutter_test.dart';
import '../lib/l10n/app_strings.dart';
import '../lib/models/planly_task.dart';

void main() {
  group('Worklio core model', () {
    test('all eight supported locales are registered', () {
      expect(
        PlanlyLocale.supported.map((locale) => locale.languageCode).toSet(),
        containsAll(<String>{'ro', 'en', 'es', 'de', 'fr', 'it', 'tr', 'pt'}),
      );
      expect(PlanlyLocale.supported, hasLength(8));
    });

    test('a multi-day task can be completed independently per date', () {
      final firstDay = DateTime(2026, 12, 7);
      final secondDay = DateTime(2026, 12, 8);
      final task = PlanlyTask(
        title: 'Prepare weekly report',
        createdAt: DateTime(2026, 12, 1),
        dueDates: <DateTime>[firstDay, secondDay],
        completedDates: <DateTime>[firstDay],
      );

      expect(task.isScheduledDateDone(firstDay), isTrue);
      expect(task.isScheduledDateDone(secondDay), isFalse);
      expect(task.scheduledDates, hasLength(2));
    });

    test('task dates and completion history survive map serialization', () {
      final firstDay = DateTime(2026, 12, 7);
      final secondDay = DateTime(2026, 12, 8);
      final task = PlanlyTask(
        id: 1,
        title: 'Prepare weekly report',
        createdAt: DateTime(2026, 12, 1),
        dueDates: <DateTime>[firstDay, secondDay],
        completedDates: <DateTime>[firstDay],
        completedByDates: const <String, String>{'2026-12-07': 'Alex'},
      );

      final restored = PlanlyTask.fromMap(task.toMap());

      expect(restored.scheduledDates, hasLength(2));
      expect(restored.isScheduledDateDone(firstDay), isTrue);
      expect(restored.isScheduledDateDone(secondDay), isFalse);
      expect(restored.completedByDates['2026-12-07'], 'Alex');
    });
  });
}
