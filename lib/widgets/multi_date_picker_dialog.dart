import 'package:flutter/material.dart';

Future<List<DateTime>?> showWorklioMultiDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required bool isRomanian,
  List<DateTime> initiallySelected = const <DateTime>[],
}) {
  var visibleMonth = DateTime(initialDate.year, initialDate.month);
  final selectedDates = initiallySelected
      .map(DateUtils.dateOnly)
      .toSet();

  return showDialog<List<DateTime>>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) {
        final firstDay = DateTime(visibleMonth.year, visibleMonth.month, 1);
        final daysInMonth = DateUtils.getDaysInMonth(
          visibleMonth.year,
          visibleMonth.month,
        );
        final mondayOffset = firstDay.weekday - 1;
        final monthLabel = MaterialLocalizations.of(dialogContext)
            .formatMonthYear(visibleMonth);
        final weekdays = isRomanian
            ? const <String>['L', 'Ma', 'Mi', 'J', 'V', 'S', 'D']
            : const <String>['M', 'Tu', 'W', 'Th', 'F', 'Sa', 'Su'];

        return AlertDialog(
          title: Text(isRomanian ? 'Alege zilele' : 'Choose dates'),
          content: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      tooltip: isRomanian ? 'Luna anterioară' : 'Previous month',
                      onPressed: () => setDialogState(() {
                        visibleMonth = DateTime(
                          visibleMonth.year,
                          visibleMonth.month - 1,
                        );
                      }),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text(
                      monthLabel,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    IconButton(
                      tooltip: isRomanian ? 'Luna următoare' : 'Next month',
                      onPressed: () => setDialogState(() {
                        visibleMonth = DateTime(
                          visibleMonth.year,
                          visibleMonth.month + 1,
                        );
                      }),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                Row(
                  children: weekdays
                      .map((day) => Expanded(
                            child: Center(
                              child: Text(
                                day,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black54,
                                ),
                              ),
                            ),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: 42,
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 4,
                    crossAxisSpacing: 4,
                    mainAxisExtent: 38,
                  ),
                  itemBuilder: (context, index) {
                    final dayNumber = index - mondayOffset + 1;
                    if (dayNumber < 1 || dayNumber > daysInMonth) {
                      return const SizedBox.shrink();
                    }
                    final date = DateTime(
                      visibleMonth.year,
                      visibleMonth.month,
                      dayNumber,
                    );
                    final isSelected = selectedDates.contains(date);
                    final isToday = DateUtils.isSameDay(date, DateTime.now());
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setDialogState(() {
                        if (isSelected) {
                          selectedDates.remove(date);
                        } else {
                          selectedDates.add(date);
                        }
                      }),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Theme.of(dialogContext).colorScheme.primary
                              : null,
                          borderRadius: BorderRadius.circular(12),
                          border: isToday && !isSelected
                              ? Border.all(
                                  color: Theme.of(dialogContext)
                                      .colorScheme
                                      .primary,
                                )
                              : null,
                        ),
                        child: Text(
                          '$dayNumber',
                          style: TextStyle(
                            fontWeight: isSelected || isToday
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: isSelected ? Colors.white : null,
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    isRomanian
                        ? '${selectedDates.length} zile selectate'
                        : '${selectedDates.length} dates selected',
                    style: Theme.of(dialogContext).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(isRomanian ? 'Anulează' : 'Cancel'),
            ),
            FilledButton(
              onPressed: selectedDates.isEmpty
                  ? null
                  : () {
                      final result = selectedDates.toList()..sort();
                      Navigator.pop(dialogContext, result);
                    },
              child: Text(isRomanian ? 'Confirmă zilele' : 'Confirm dates'),
            ),
          ],
        );
      },
    ),
  );
}
