import 'dart:convert';

class PlanlyTask {
  const PlanlyTask({
    this.id,
    required this.title,
    this.isDone = false,
    required this.createdAt,
    this.dueAt,
    this.dueDates = const [],
    this.reminderAt,
    this.assignedTo,
  });

  final int? id;
  final String title;
  final bool isDone;
  final DateTime createdAt;
  final DateTime? dueAt;
  final List<DateTime> dueDates;
  final DateTime? reminderAt;
  final String? assignedTo;

  List<DateTime> get scheduledDates {
    if (dueDates.isNotEmpty) return dueDates;
    return dueAt == null ? const [] : [dueAt!];
  }

  PlanlyTask copyWith({
    int? id,
    String? title,
    bool? isDone,
    DateTime? createdAt,
    DateTime? dueAt,
    List<DateTime>? dueDates,
    DateTime? reminderAt,
    String? assignedTo,
    bool clearDueAt = false,
    bool clearReminderAt = false,
    bool clearAssignedTo = false,
  }) {
    return PlanlyTask(
      id: id ?? this.id,
      title: title ?? this.title,
      isDone: isDone ?? this.isDone,
      createdAt: createdAt ?? this.createdAt,
      dueAt: clearDueAt ? null : (dueAt ?? this.dueAt),
      dueDates: dueDates ?? this.dueDates,
      reminderAt: clearReminderAt ? null : (reminderAt ?? this.reminderAt),
      assignedTo: clearAssignedTo ? null : (assignedTo ?? this.assignedTo),
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'is_done': isDone ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
        'due_at': (dueDates.isNotEmpty ? dueDates.first : dueAt)?.toIso8601String(),
        'due_dates': dueDates.isEmpty
            ? (dueAt == null ? null : '[${dueAt!.toIso8601String()}]')
            : '[${dueDates.map((date) => '"${date.toIso8601String()}"').join(',')}]',
        'reminder_at': reminderAt?.toIso8601String(),
        'assigned_to': assignedTo,
      };

  factory PlanlyTask.fromMap(Map<String, Object?> map) {
    final rawDates = map['due_dates'] as String?;
    final parsedDates = <DateTime>[];
    if (rawDates != null && rawDates.isNotEmpty) {
      try {
        final decoded = (jsonDecode(rawDates) as List).whereType<String>();
        parsedDates.addAll(decoded.map(DateTime.parse));
      } catch (_) {}
    }
    final legacyDueAt = map['due_at'] == null ? null : DateTime.parse(map['due_at'] as String);
    if (parsedDates.isEmpty && legacyDueAt != null) parsedDates.add(legacyDueAt);
    return PlanlyTask(
      id: map['id'] as int,
      title: map['title'] as String,
      isDone: (map['is_done'] as int) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      dueAt: legacyDueAt ?? (parsedDates.isEmpty ? null : parsedDates.first),
      dueDates: parsedDates,
      reminderAt: map['reminder_at'] == null ? null : DateTime.parse(map['reminder_at'] as String),
      assignedTo: map['assigned_to'] as String?,
    );
  }
}
