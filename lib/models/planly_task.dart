import 'dart:convert';

class PlanlyTask {
  const PlanlyTask({
    this.id,
    required this.title,
    this.isDone = false,
    required this.createdAt,
    this.dueAt,
    this.dueDates = const [],
    this.completedDates = const [],
    this.reminderAt,
    this.assignedTo,
    this.category = '',
    this.priority = 'normal',
    this.recurrence = 'none',
    this.recurrenceEnd,
    this.createdBy,
    this.completedByDates = const {},
  });

  final int? id;
  final String title;
  final bool isDone;
  final DateTime createdAt;
  final DateTime? dueAt;
  final List<DateTime> dueDates;
  final List<DateTime> completedDates;
  final DateTime? reminderAt;
  final String? assignedTo;
  final String category;
  final String priority;
  final String recurrence;
  final DateTime? recurrenceEnd;
  final String? createdBy;
  final Map<String, String> completedByDates;

  List<DateTime> get scheduledDates {
    if (dueDates.isNotEmpty) return dueDates;
    return dueAt == null ? const [] : [dueAt!];
  }

  bool isScheduledDateDone(DateTime date) =>
      completedDates.any((item) => item.year == date.year && item.month == date.month && item.day == date.day);

  PlanlyTask copyWith({
    int? id, String? title, bool? isDone, DateTime? createdAt,
    DateTime? dueAt, List<DateTime>? dueDates, List<DateTime>? completedDates,
    DateTime? reminderAt, String? assignedTo, String? category,
    String? priority, String? recurrence, DateTime? recurrenceEnd,
    String? createdBy, Map<String, String>? completedByDates,
    bool clearDueAt = false, bool clearReminderAt = false,
    bool clearAssignedTo = false, bool clearRecurrenceEnd = false,
  }) => PlanlyTask(
    id: id ?? this.id,
    title: title ?? this.title,
    isDone: isDone ?? this.isDone,
    createdAt: createdAt ?? this.createdAt,
    dueAt: clearDueAt ? null : (dueAt ?? this.dueAt),
    dueDates: dueDates ?? this.dueDates,
    completedDates: completedDates ?? this.completedDates,
    reminderAt: clearReminderAt ? null : (reminderAt ?? this.reminderAt),
    assignedTo: clearAssignedTo ? null : (assignedTo ?? this.assignedTo),
    category: category ?? this.category,
    priority: priority ?? this.priority,
    recurrence: recurrence ?? this.recurrence,
    recurrenceEnd: clearRecurrenceEnd ? null : (recurrenceEnd ?? this.recurrenceEnd),
    createdBy: createdBy ?? this.createdBy,
    completedByDates: completedByDates ?? this.completedByDates,
  );

  Map<String, Object?> toMap() => {
    'id': id, 'title': title, 'is_done': isDone ? 1 : 0,
    'created_at': createdAt.toIso8601String(),
    'due_at': (dueDates.isNotEmpty ? dueDates.first : dueAt)?.toIso8601String(),
    'due_dates': jsonEncode(scheduledDates.map((date) => date.toIso8601String()).toList()),
    'completed_dates': jsonEncode(completedDates.map((date) => date.toIso8601String()).toList()),
    'reminder_at': reminderAt?.toIso8601String(), 'assigned_to': assignedTo,
    'category': category, 'priority': priority, 'recurrence': recurrence,
    'recurrence_end': recurrenceEnd?.toIso8601String(),
    'created_by': createdBy,
    'completed_by_dates': jsonEncode(completedByDates),
  };

  factory PlanlyTask.fromMap(Map<String, Object?> map) {
    final rawDates = map['due_dates'] as String?;
    final parsedDates = <DateTime>[];
    if (rawDates != null && rawDates.isNotEmpty) {
      try { parsedDates.addAll((jsonDecode(rawDates) as List).whereType<String>().map(DateTime.parse)); } catch (_) {}
    }
    final legacyDueAt = map['due_at'] == null ? null : DateTime.parse(map['due_at'] as String);
    if (parsedDates.isEmpty && legacyDueAt != null) parsedDates.add(legacyDueAt);
    final parsedCompletedDates = <DateTime>[];
    final rawCompletedDates = map['completed_dates'] as String?;
    if (rawCompletedDates != null && rawCompletedDates.isNotEmpty) {
      try { parsedCompletedDates.addAll((jsonDecode(rawCompletedDates) as List).whereType<String>().map(DateTime.parse)); } catch (_) {}
    }
    if (parsedCompletedDates.isEmpty && (map['is_done'] as int? ?? 0) == 1) parsedCompletedDates.addAll(parsedDates);
    final completedByDates = <String, String>{};
    final rawCompletedBy = map['completed_by_dates'] as String?;
    if (rawCompletedBy != null && rawCompletedBy.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawCompletedBy);
        if (decoded is Map) {
          for (final entry in decoded.entries) {
            if (entry.key is String && entry.value is String) {
              completedByDates[entry.key as String] = entry.value as String;
            }
          }
        }
      } catch (_) {}
    }
    return PlanlyTask(
      id: map['id'] as int, title: map['title'] as String,
      isDone: (map['is_done'] as int) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      dueAt: legacyDueAt ?? (parsedDates.isEmpty ? null : parsedDates.first),
      dueDates: parsedDates, completedDates: parsedCompletedDates,
      reminderAt: map['reminder_at'] == null ? null : DateTime.parse(map['reminder_at'] as String),
      assignedTo: map['assigned_to'] as String?,
      category: map['category'] as String? ?? '',
      priority: map['priority'] as String? ?? 'normal',
      recurrence: map['recurrence'] as String? ?? 'none',
      recurrenceEnd: map['recurrence_end'] == null ? null : DateTime.tryParse(map['recurrence_end'] as String),
      createdBy: map['created_by'] as String?,
      completedByDates: completedByDates,
    );
  }
}
