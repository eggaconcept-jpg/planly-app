import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:worklio/widgets/multi_date_picker_dialog.dart';

void main() {
  testWidgets('preselects the calendar day chosen before opening task form',
      (tester) async {
    final selectedDate = DateTime(2026, 12, 28);
    List<DateTime>? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                result = await showWorklioMultiDatePicker(
                  context: context,
                  initialDate: selectedDate,
                  initiallySelected: <DateTime>[selectedDate],
                  isRomanian: true,
                );
              },
              child: const Text('Open picker'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open picker'));
    await tester.pumpAndSettle();

    expect(find.text('1 zile selectate'), findsOneWidget);
    expect(tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Confirmă zilele'),
    ).onPressed, isNotNull);

    await tester.tap(find.text('Confirmă zilele'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result, hasLength(1));
    expect(result!.single.year, selectedDate.year);
    expect(result!.single.month, selectedDate.month);
    expect(result!.single.day, selectedDate.day);
  });
}
