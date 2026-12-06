class PlanlyTask {
  const PlanlyTask({
    this.id,
    required this.title,
    this.isDone = false,
    required this.createdAt,
    this.dueAt,
  });

  final int? id;
  final String title;
  final bool isDone;
  final DateTime createdAt;
  final DateTime? dueAt;

  PlanlyTask copyWith({
    int? id,
    String? title,
    bool? isDone,
    DateTime? createdAt,
    DateTime? dueAt,
    bool clearDueAt = false,
  }) {
    return PlanlyTask(
      id: id ?? this.id,
      title: title ?? this.title,
      isDone: isDone ?? this.isDone,
      createdAt: createdAt ?? this.createdAt,
      dueAt: clearDueAt ? null : (dueAt ?? this.dueAt),
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'is_done': isDone ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
        'due_at': dueAt?.toIso8601String(),
      };

  factory PlanlyTask.fromMap(Map<String, Object?> map) {
    return PlanlyTask(
      id: map['id'] as int,
      title: map['title'] as String,
      isDone: (map['is_done'] as int) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      dueAt: map['due_at'] == null
          ? null
          : DateTime.parse(map['due_at'] as String),
    );
  }
}
