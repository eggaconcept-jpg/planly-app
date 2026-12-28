import 'dart:async';
import 'dart:convert';

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../models/planly_task.dart';

class TaskDatabase {
  TaskDatabase._();

  static final TaskDatabase instance = TaskDatabase._();
  static const _databaseName = 'planly.db';
  static const _databaseVersion = 13;
  final StreamController<void> _changes = StreamController<void>.broadcast();
  final StreamController<void> _remoteChanges = StreamController<void>.broadcast();
  Stream<void> get changes => _changes.stream;
  Stream<void> get remoteChanges => _remoteChanges.stream;
  void _notifyChanged() { if (!_changes.isClosed) _changes.add(null); }
  void _notifyRemoteChanged() { if (!_remoteChanges.isClosed) _remoteChanges.add(null); }
  static const _uuid = Uuid();
  Database? _database;

  String _now() => DateTime.now().toUtc().toIso8601String();

  bool _isRemoteNewer(String remote, String local) {
    final remoteDate = DateTime.tryParse(remote);
    final localDate = DateTime.tryParse(local);
    if (remoteDate != null && localDate != null) {
      return remoteDate.isAfter(localDate);
    }
    return remote.compareTo(local) > 0;
  }

  Future<Database> get database async {
    if (_database != null) return _database!;

    final databasePath = await getDatabasesPath();
    final dbPath = path.join(databasePath, _databaseName);

    _database = await openDatabase(
      dbPath,
      version: _databaseVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE tasks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            is_done INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            due_at TEXT,
            due_dates TEXT,
            completed_dates TEXT,
            reminder_at TEXT,
            assigned_to TEXT,
            category TEXT NOT NULL DEFAULT '',
            priority TEXT NOT NULL DEFAULT 'normal',
            recurrence TEXT NOT NULL DEFAULT 'none',
            recurrence_end TEXT,
            task_uuid TEXT,
            updated_at TEXT,
            is_deleted INTEGER NOT NULL DEFAULT 0,
            is_shared INTEGER NOT NULL DEFAULT 0,
            created_by TEXT,
            completed_by_dates TEXT
          )
        ''');
        await _createProjectTables(db);
        await _createSettingsTable(db);
        await _createTaskExtrasTables(db);
        await db.execute('CREATE UNIQUE INDEX IF NOT EXISTS idx_tasks_task_uuid ON tasks(task_uuid)');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE tasks ADD COLUMN reminder_at TEXT');
        }
        if (oldVersion < 3) {
          // New installs/upgrades from v2 receive the current project schema.
          await _createProjectTables(db);
        }
        if (oldVersion >= 3 && oldVersion < 4) {
          await db.execute('ALTER TABLE shared_project_tasks ADD COLUMN created_by TEXT');
          await db.execute('ALTER TABLE shared_project_tasks ADD COLUMN completed_by TEXT');
          await db.execute('ALTER TABLE shared_project_tasks ADD COLUMN completed_at TEXT');
        }
        if (oldVersion < 4) {
          await _createSettingsTable(db);
        }
        if (oldVersion >= 3 && oldVersion < 5) {
          await db.execute('ALTER TABLE shared_projects ADD COLUMN share_id TEXT');
          await db.execute('ALTER TABLE shared_projects ADD COLUMN updated_at TEXT');
          await db.execute('ALTER TABLE shared_project_tasks ADD COLUMN task_uuid TEXT');
          await db.execute('ALTER TABLE shared_project_tasks ADD COLUMN updated_at TEXT');
          await db.execute('ALTER TABLE shared_project_tasks ADD COLUMN is_deleted INTEGER NOT NULL DEFAULT 0');
          final projects = await db.query('shared_projects', columns: ['id', 'created_at']);
          for (final project in projects) {
            final id = project['id'] as int;
            await db.update('shared_projects', {
              'share_id': _uuid.v4(),
              'updated_at': project['created_at'] as String? ?? _now(),
            }, where: 'id = ?', whereArgs: [id]);
          }
          final tasks = await db.query('shared_project_tasks', columns: ['id', 'created_at']);
          for (final task in tasks) {
            final id = task['id'] as int;
            await db.update('shared_project_tasks', {
              'task_uuid': _uuid.v4(),
              'updated_at': task['created_at'] as String? ?? _now(),
            }, where: 'id = ?', whereArgs: [id]);
          }
          await db.execute('CREATE UNIQUE INDEX IF NOT EXISTS idx_shared_projects_share_id ON shared_projects(share_id)');
          await db.execute('CREATE UNIQUE INDEX IF NOT EXISTS idx_shared_project_tasks_task_uuid ON shared_project_tasks(task_uuid)');
        }
        if (oldVersion < 6) {
          await db.execute('ALTER TABLE tasks ADD COLUMN due_dates TEXT');
          await db.execute('ALTER TABLE tasks ADD COLUMN assigned_to TEXT');
          if (oldVersion >= 3) {
            await db.execute('ALTER TABLE shared_project_tasks ADD COLUMN due_dates TEXT');
            await db.execute('ALTER TABLE shared_project_tasks ADD COLUMN assigned_to TEXT');
          }
        }
        if (oldVersion < 7) {
          await db.execute('ALTER TABLE tasks ADD COLUMN completed_dates TEXT');
          if (oldVersion >= 3) {
            await db.execute('ALTER TABLE shared_project_tasks ADD COLUMN completed_dates TEXT');
          }
        }
        if (oldVersion < 8) {
          await db.execute("ALTER TABLE tasks ADD COLUMN category TEXT NOT NULL DEFAULT ''");
          await db.execute("ALTER TABLE tasks ADD COLUMN priority TEXT NOT NULL DEFAULT 'normal'");
          await db.execute("ALTER TABLE tasks ADD COLUMN recurrence TEXT NOT NULL DEFAULT 'none'");
          await db.execute('ALTER TABLE tasks ADD COLUMN recurrence_end TEXT');
          if (oldVersion >= 3) {
            await db.execute("ALTER TABLE shared_project_tasks ADD COLUMN category TEXT NOT NULL DEFAULT ''");
            await db.execute("ALTER TABLE shared_project_tasks ADD COLUMN priority TEXT NOT NULL DEFAULT 'normal'");
            await db.execute("ALTER TABLE shared_project_tasks ADD COLUMN recurrence TEXT NOT NULL DEFAULT 'none'");
            await db.execute('ALTER TABLE shared_project_tasks ADD COLUMN recurrence_end TEXT');
          }
        }
        if (oldVersion < 9) {
          await db.execute('ALTER TABLE tasks ADD COLUMN task_uuid TEXT');
          await db.execute('ALTER TABLE tasks ADD COLUMN updated_at TEXT');
          await db.execute('ALTER TABLE tasks ADD COLUMN is_deleted INTEGER NOT NULL DEFAULT 0');
          if (oldVersion >= 3) {
            await db.execute('ALTER TABLE shared_projects ADD COLUMN is_deleted INTEGER NOT NULL DEFAULT 0');
          }
          final rows = await db.query('tasks', columns: ['id', 'created_at']);
          for (final row in rows) {
            await db.update('tasks', {'task_uuid': _uuid.v4(), 'updated_at': row['created_at'] ?? _now()}, where: 'id = ?', whereArgs: [row['id']]);
          }
          await db.execute('CREATE UNIQUE INDEX IF NOT EXISTS idx_tasks_task_uuid ON tasks(task_uuid)');
        }
        if (oldVersion < 10) {
          await db.execute('ALTER TABLE tasks ADD COLUMN is_shared INTEGER NOT NULL DEFAULT 0');
          if (oldVersion >= 3) {
            await db.execute('ALTER TABLE shared_projects ADD COLUMN is_workspace_shared INTEGER NOT NULL DEFAULT 0');
          }
        }
        if (oldVersion < 11) {
          await _createTaskExtrasTables(db);
        }
        if (oldVersion < 13) {
          final existingColumns = await db.rawQuery('PRAGMA table_info(tasks)');
          final existingNames = existingColumns.map((column) => column['name'] as String).toSet();
          if (!existingNames.contains('created_by')) {
            await db.execute('ALTER TABLE tasks ADD COLUMN created_by TEXT');
          }
          if (!existingNames.contains('completed_by_dates')) {
            await db.execute('ALTER TABLE tasks ADD COLUMN completed_by_dates TEXT');
          }
        }
        if (oldVersion < 12) {
          const columnsToAdd = {
            'task_subtasks': {'item_uuid': 'TEXT', 'is_deleted': 'INTEGER NOT NULL DEFAULT 0'},
            'task_comments': {'item_uuid': 'TEXT'},
            'task_attachments': {'item_uuid': 'TEXT'},
            'task_activity': {'item_uuid': 'TEXT'},
          };
          for (final entry in columnsToAdd.entries) {
            final existingColumns = await db.rawQuery('PRAGMA table_info(${entry.key})');
            final existingNames = existingColumns.map((column) => column['name'] as String).toSet();
            for (final column in entry.value.entries) {
              if (!existingNames.contains(column.key)) {
                await db.execute('ALTER TABLE ${entry.key} ADD COLUMN ${column.key} ${column.value}');
              }
            }
            final rows = await db.query(entry.key, columns: ['id', 'item_uuid']);
            for (final row in rows) {
              if (row['item_uuid'] == null) {
                await db.update(entry.key, {'item_uuid': _uuid.v4()}, where: 'id = ?', whereArgs: [row['id']]);
              }
            }
          }
          await db.execute('CREATE UNIQUE INDEX IF NOT EXISTS idx_task_subtasks_item_uuid ON task_subtasks(item_uuid)');
          await db.execute('CREATE UNIQUE INDEX IF NOT EXISTS idx_task_comments_item_uuid ON task_comments(item_uuid)');
          await db.execute('CREATE UNIQUE INDEX IF NOT EXISTS idx_task_attachments_item_uuid ON task_attachments(item_uuid)');
          await db.execute('CREATE UNIQUE INDEX IF NOT EXISTS idx_task_activity_item_uuid ON task_activity(item_uuid)');
        }
      },
    );
    return _database!;
  }

  Future<void> _createProjectTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE shared_projects (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        created_at TEXT NOT NULL,
        share_id TEXT,
        updated_at TEXT,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        is_workspace_shared INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE shared_project_tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        project_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        is_done INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        created_by TEXT,
        completed_by TEXT,
        completed_at TEXT,
        due_dates TEXT,
        completed_dates TEXT,
        assigned_to TEXT,
        task_uuid TEXT,
        updated_at TEXT,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        category TEXT NOT NULL DEFAULT '',
        priority TEXT NOT NULL DEFAULT 'normal',
        recurrence TEXT NOT NULL DEFAULT 'none',
        recurrence_end TEXT,
        FOREIGN KEY(project_id) REFERENCES shared_projects(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('CREATE UNIQUE INDEX IF NOT EXISTS idx_shared_projects_share_id ON shared_projects(share_id)');
    await db.execute('CREATE UNIQUE INDEX IF NOT EXISTS idx_shared_project_tasks_task_uuid ON shared_project_tasks(task_uuid)');
  }

  /// Extra task data is stored separately so existing task records and IDs remain compatible.
  Future<void> _createTaskExtrasTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS task_subtasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_uuid TEXT,
        task_uuid TEXT NOT NULL,
        title TEXT NOT NULL,
        is_done INTEGER NOT NULL DEFAULT 0,
        position INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_task_subtasks_task ON task_subtasks(task_uuid)');
    await db.execute('CREATE UNIQUE INDEX IF NOT EXISTS idx_task_subtasks_item_uuid ON task_subtasks(item_uuid)');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS task_comments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_uuid TEXT,
        task_uuid TEXT NOT NULL,
        author TEXT NOT NULL,
        body TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_task_comments_task ON task_comments(task_uuid, created_at)');
    await db.execute('CREATE UNIQUE INDEX IF NOT EXISTS idx_task_comments_item_uuid ON task_comments(item_uuid)');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS task_attachments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_uuid TEXT,
        task_uuid TEXT NOT NULL,
        file_path TEXT NOT NULL,
        file_name TEXT NOT NULL,
        mime_type TEXT,
        file_size INTEGER,
        created_at TEXT NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_task_attachments_task ON task_attachments(task_uuid)');
    await db.execute('CREATE UNIQUE INDEX IF NOT EXISTS idx_task_attachments_item_uuid ON task_attachments(item_uuid)');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS task_activity (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_uuid TEXT,
        task_uuid TEXT NOT NULL,
        actor TEXT NOT NULL,
        action TEXT NOT NULL,
        details TEXT,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_task_activity_task ON task_activity(task_uuid, created_at DESC)');
    await db.execute('CREATE UNIQUE INDEX IF NOT EXISTS idx_task_activity_item_uuid ON task_activity(item_uuid)');
  }

  Future<void> _createSettingsTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE app_settings (
        setting_key TEXT PRIMARY KEY,
        setting_value TEXT NOT NULL
      )
    ''');
  }

  Future<String?> getParticipantName() async {
    final db = await database;
    final rows = await db.query('app_settings',
        columns: ['setting_value'],
        where: 'setting_key = ?', whereArgs: ['participant_name'], limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['setting_value'] as String?;
  }

  Future<void> saveParticipantName(String name) async {
    final db = await database;
    await db.insert('app_settings', {
      'setting_key': 'participant_name',
      'setting_value': name,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query('app_settings',
        columns: ['setting_value'],
        where: 'setting_key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['setting_value'] as String?;
  }

  Future<void> saveSetting(String key, String value) async {
    final db = await database;
    await db.insert('app_settings', {
      'setting_key': key,
      'setting_value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<PlanlyTask>> getTasks() async {
    final db = await database;
    final rows = await db.query('tasks', where: 'is_deleted = 0', orderBy: 'is_done ASC, created_at DESC');
    return rows.map(PlanlyTask.fromMap).toList();
  }

  Future<PlanlyTask> addTask(String title, {DateTime? dueAt, List<DateTime> dueDates = const [], DateTime? reminderAt, String? assignedTo, String category = '', String priority = 'normal', String recurrence = 'none', DateTime? recurrenceEnd}) async {
    final db = await database;
    final participantName = await getParticipantName();
    final task = PlanlyTask(
      title: title,
      createdAt: DateTime.now(),
      dueAt: dueAt ?? (dueDates.isEmpty ? null : dueDates.first),
      dueDates: dueDates,
      reminderAt: reminderAt,
      assignedTo: assignedTo,
      category: category,
      priority: priority,
      recurrence: recurrence,
      recurrenceEnd: recurrenceEnd,
      createdBy: participantName?.trim().isNotEmpty == true ? participantName!.trim() : 'You',
    );
    final isShared = await getSetting('workspace_share_active') == '1';
    final id = await db.insert('tasks', task.toMap()..addAll({'task_uuid': _uuid.v4(), 'updated_at': _now(), 'is_deleted': 0, 'is_shared': isShared ? 1 : 0}));
    _notifyChanged();
    return task.copyWith(id: id);
  }

  Future<void> updateTask(PlanlyTask task) async {
    if (task.id == null) return;
    final db = await database;
    final rows = await db.query('tasks', columns: ['task_uuid', 'is_shared'], where: 'id = ?', whereArgs: [task.id], limit: 1);
    if (rows.isEmpty) return;
    await db.update('tasks', task.toMap()..remove('id')..addAll({'task_uuid': rows.first['task_uuid'] ?? _uuid.v4(), 'updated_at': _now(), 'is_deleted': 0, 'is_shared': rows.first['is_shared'] ?? 0}),
        where: 'id = ?', whereArgs: [task.id]);
    _notifyChanged();
  }

  Future<void> setTaskDone(PlanlyTask task, bool isDone, {String actor = 'You'}) async {
    if (task.id == null) return;
    final actors = Map<String, String>.from(task.completedByDates);
    if (isDone) {
      actors['__task__'] = actor.trim().isEmpty ? 'You' : actor.trim();
    } else {
      actors.remove('__task__');
    }
    await updateTask(task.copyWith(isDone: isDone, completedByDates: actors));
  }

  Future<void> setTaskDateDone(PlanlyTask task, DateTime date, bool isDone, {String actor = 'You'}) async {
    if (task.id == null) return;
    final completed = task.completedDates.where((item) =>
      !(item.year == date.year && item.month == date.month && item.day == date.day)).toList();
    final key = '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final actors = Map<String, String>.from(task.completedByDates);
    if (isDone) {
      completed.add(DateTime(date.year, date.month, date.day));
      actors[key] = actor.trim().isEmpty ? 'You' : actor.trim();
    } else {
      actors.remove(key);
    }
    final allDone = task.scheduledDates.isNotEmpty && task.scheduledDates.every((scheduled) =>
      completed.any((item) => item.year == scheduled.year && item.month == scheduled.month && item.day == scheduled.day));
    await updateTask(task.copyWith(isDone: allDone, completedDates: completed, completedByDates: actors));
  }

  Future<void> clearAllTasks() async {
    final db = await database;
    await db.update('tasks', {'is_deleted': 1, 'updated_at': _now()}, where: 'is_deleted = 0');
    _notifyChanged();
  }

  Future<void> deleteTask(int id) async {
    final db = await database;
    await db.update('tasks', {'is_deleted': 1, 'updated_at': _now()}, where: 'id = ?', whereArgs: [id]);
    _notifyChanged();
  }

  Future<String?> _taskUuidForId(int taskId) async {
    final db = await database;
    final rows = await db.query('tasks', columns: ['task_uuid'], where: 'id = ? AND is_deleted = 0', whereArgs: [taskId], limit: 1);
    return rows.isEmpty ? null : rows.first['task_uuid'] as String?;
  }

  Future<void> _recordTaskActivity(String taskUuid, String actor, String action, [String? details]) async {
    final db = await database;
    await db.insert('task_activity', {
      'item_uuid': _uuid.v4(),
      'task_uuid': taskUuid, 'actor': actor.trim().isEmpty ? 'You' : actor.trim(),
      'action': action, 'details': details, 'created_at': _now(),
    });
    _notifyChanged();
  }

  Future<List<Map<String, Object?>>> getTaskSubtasks(int taskId) async {
    final uuid = await _taskUuidForId(taskId);
    if (uuid == null) return [];
    final db = await database;
    return db.query('task_subtasks', where: 'task_uuid = ? AND is_deleted = 0', whereArgs: [uuid], orderBy: 'position ASC, id ASC');
  }

  Future<int> addTaskSubtask(int taskId, String title) async {
    final clean = title.trim();
    if (clean.isEmpty) throw ArgumentError('Subtask title cannot be empty.');
    final uuid = await _taskUuidForId(taskId);
    if (uuid == null) throw StateError('Task not found.');
    final db = await database;
    final count = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM task_subtasks WHERE task_uuid = ?', [uuid])) ?? 0;
    final id = await db.insert('task_subtasks', {'item_uuid': _uuid.v4(), 'task_uuid': uuid, 'title': clean, 'is_done': 0, 'position': count, 'created_at': _now(), 'updated_at': _now()});
    final actor = await getParticipantName() ?? 'You';
    await _recordTaskActivity(uuid, actor, 'subtask_added', clean);
    return id;
  }

  Future<void> setTaskSubtaskDone(int subtaskId, bool done, {String? actor}) async {
    final db = await database;
    final rows = await db.query('task_subtasks', columns: ['task_uuid'], where: 'id = ?', whereArgs: [subtaskId], limit: 1);
    if (rows.isEmpty) return;
    final uuid = rows.first['task_uuid'] as String;
    await db.update('task_subtasks', {'is_done': done ? 1 : 0, 'updated_at': _now()}, where: 'id = ?', whereArgs: [subtaskId]);
    final participant = actor ?? await getParticipantName() ?? 'You';
    await _recordTaskActivity(uuid, participant, done ? 'subtask_completed' : 'subtask_reopened');
  }

  Future<void> deleteTaskSubtask(int subtaskId) async {
    final db = await database;
    final rows = await db.query('task_subtasks', columns: ['task_uuid', 'title'], where: 'id = ?', whereArgs: [subtaskId], limit: 1);
    if (rows.isEmpty) return;
    await db.update('task_subtasks', {'is_deleted': 1, 'updated_at': _now()}, where: 'id = ?', whereArgs: [subtaskId]);
    final actor = await getParticipantName() ?? 'You';
    await _recordTaskActivity(rows.first['task_uuid'] as String, actor, 'subtask_deleted', rows.first['title'] as String?);
  }

  Future<int> addTaskComment(int taskId, String author, String body) async {
    final clean = body.trim();
    if (clean.isEmpty) throw ArgumentError('Comment cannot be empty.');
    final uuid = await _taskUuidForId(taskId);
    if (uuid == null) throw StateError('Task not found.');
    final db = await database;
    final now = _now();
    final id = await db.insert('task_comments', {'item_uuid': _uuid.v4(), 'task_uuid': uuid, 'author': author.trim().isEmpty ? 'You' : author.trim(), 'body': clean, 'created_at': now, 'updated_at': now, 'is_deleted': 0});
    await _recordTaskActivity(uuid, author, 'comment_added');
    return id;
  }

  Future<List<Map<String, Object?>>> getTaskComments(int taskId) async {
    final uuid = await _taskUuidForId(taskId);
    if (uuid == null) return [];
    final db = await database;
    return db.query('task_comments', where: 'task_uuid = ? AND is_deleted = 0', whereArgs: [uuid], orderBy: 'created_at ASC');
  }

  Future<void> deleteTaskComment(int commentId) async {
    final db = await database;
    final rows = await db.query('task_comments', columns: ['task_uuid'], where: 'id = ?', whereArgs: [commentId], limit: 1);
    if (rows.isEmpty) return;
    await db.update('task_comments', {'is_deleted': 1, 'updated_at': _now()}, where: 'id = ?', whereArgs: [commentId]);
    final actor = await getParticipantName() ?? 'You';
    await _recordTaskActivity(rows.first['task_uuid'] as String, actor, 'comment_deleted');
  }

  Future<int> addTaskAttachment(int taskId, {required String filePath, required String fileName, String? mimeType, int? fileSize}) async {
    final uuid = await _taskUuidForId(taskId);
    if (uuid == null) throw StateError('Task not found.');
    final db = await database;
    final id = await db.insert('task_attachments', {'item_uuid': _uuid.v4(), 'task_uuid': uuid, 'file_path': filePath, 'file_name': fileName, 'mime_type': mimeType, 'file_size': fileSize, 'created_at': _now(), 'is_deleted': 0});
    final actor = await getParticipantName() ?? 'You';
    await _recordTaskActivity(uuid, actor, 'attachment_added', fileName);
    return id;
  }

  Future<List<Map<String, Object?>>> getTaskAttachments(int taskId) async {
    final uuid = await _taskUuidForId(taskId);
    if (uuid == null) return [];
    final db = await database;
    return db.query('task_attachments', where: 'task_uuid = ? AND is_deleted = 0', whereArgs: [uuid], orderBy: 'created_at DESC');
  }

  Future<void> deleteTaskAttachment(int attachmentId) async {
    final db = await database;
    final rows = await db.query('task_attachments', columns: ['task_uuid', 'file_name'], where: 'id = ?', whereArgs: [attachmentId], limit: 1);
    if (rows.isEmpty) return;
    await db.update('task_attachments', {'is_deleted': 1}, where: 'id = ?', whereArgs: [attachmentId]);
    final actor = await getParticipantName() ?? 'You';
    await _recordTaskActivity(rows.first['task_uuid'] as String, actor, 'attachment_removed', rows.first['file_name'] as String?);
  }

  Future<List<Map<String, Object?>>> getTaskActivity(int taskId, {int limit = 100}) async {
    final uuid = await _taskUuidForId(taskId);
    if (uuid == null) return [];
    final db = await database;
    return db.query('task_activity', where: 'task_uuid = ?', whereArgs: [uuid], orderBy: 'created_at DESC', limit: limit.clamp(1, 500).toInt());
  }

  Future<List<Map<String, Object?>>> getSharedProjects() async {
    final db = await database;
    return db.query('shared_projects', where: 'is_deleted = 0', orderBy: 'created_at DESC');
  }

  Future<int> addSharedProject(String name) async {
    final db = await database;
    final now = _now();
    final activeWorkspace = await getSetting('workspace_share_active') == '1';
    final id = await db.insert('shared_projects', {
      'name': name,
      'created_at': now,
      'updated_at': now,
      'share_id': _uuid.v4(),
      'is_deleted': 0,
      'is_workspace_shared': activeWorkspace ? 1 : 0,
    });
    _notifyChanged();
    return id;
  }

  Future<int> getOrCreateSharedProject(String shareId, {String name = 'Shared project'}) async {
    final db = await database;
    final rows = await db.query('shared_projects',
        columns: ['id'], where: 'share_id = ?', whereArgs: [shareId], limit: 1);
    final activeWorkspace = await getSetting('workspace_share_active') == '1';
    if (rows.isNotEmpty) {
      final existingId = rows.first['id'] as int;
      if (activeWorkspace) {
        await db.update('shared_projects', {'is_workspace_shared': 1},
            where: 'id = ?', whereArgs: [existingId]);
        _notifyChanged();
      }
      return existingId;
    }
    final id = await db.insert('shared_projects', {
      'name': name,
      'created_at': _now(),
      'updated_at': _now(),
      'share_id': shareId,
      'is_deleted': 0,
      'is_workspace_shared': activeWorkspace ? 1 : 0,
    });
    _notifyChanged();
    return id;
  }

  Future<String?> getProjectShareId(int projectId) async {
    final db = await database;
    final rows = await db.query('shared_projects',
        columns: ['share_id'], where: 'id = ?', whereArgs: [projectId], limit: 1);
    return rows.isEmpty ? null : rows.first['share_id'] as String?;
  }

  Future<void> deleteSharedProject(int id) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update('shared_project_tasks', {'is_deleted': 1, 'updated_at': _now()}, where: 'project_id = ?', whereArgs: [id]);
      await txn.update('shared_projects', {'is_deleted': 1, 'updated_at': _now()}, where: 'id = ?', whereArgs: [id]);
      _notifyChanged();
    });
  }

  Future<List<Map<String, Object?>>> getProjectTasks(int projectId) async {
    final db = await database;
    return db.query('shared_project_tasks',
        where: 'project_id = ? AND is_deleted = 0',
        whereArgs: [projectId], orderBy: 'created_at DESC');
  }

  Future<int> addProjectTask(int projectId, String title, String createdBy, {String? assignedTo, List<DateTime> dueDates = const []}) async {
    final db = await database;
    final now = _now();
    final id = await db.insert('shared_project_tasks', {
      'project_id': projectId,
      'task_uuid': _uuid.v4(),
      'title': title,
      'is_done': 0,
      'created_at': now,
      'updated_at': now,
      'is_deleted': 0,
      'created_by': createdBy,
      'assigned_to': assignedTo,
      'category': '',
      'priority': 'normal',
      'recurrence': 'none',
      'recurrence_end': null,
      'due_dates': jsonEncode(dueDates.map((date) => date.toIso8601String()).toList()),
    });
    _notifyChanged();
    return id;
  }

  Future<void> replaceProjectTasksFromPlan(int projectId, List<PlanlyTask> tasks, String createdBy) async {
    final db = await database;
    await db.transaction((txn) async {
      final existing = await txn.query('shared_project_tasks',
          where: 'project_id = ?', whereArgs: [projectId]);
      for (final row in existing) {
        await txn.update('shared_project_tasks', {
          'is_deleted': 1,
          'updated_at': _now(),
        }, where: 'id = ?', whereArgs: [row['id']]);
      }
      for (final task in tasks) {
        await txn.insert('shared_project_tasks', {
          'project_id': projectId,
          'task_uuid': _uuid.v4(),
          'title': task.title,
          'is_done': task.isDone ? 1 : 0,
          'created_at': task.createdAt.toUtc().toIso8601String(),
          'updated_at': _now(),
          'is_deleted': 0,
          'created_by': createdBy,
          'assigned_to': task.assignedTo,
          'category': task.category,
          'priority': task.priority,
          'recurrence': task.recurrence,
          'recurrence_end': task.recurrenceEnd?.toIso8601String(),
          'due_dates': jsonEncode(task.scheduledDates.map((date) => date.toIso8601String()).toList()),
          'completed_dates': jsonEncode(task.completedDates.map((date) => date.toIso8601String()).toList()),
        });
      }
      await txn.update('shared_projects', {'updated_at': _now()},
          where: 'id = ?', whereArgs: [projectId]);
      _notifyChanged();
    });
  }

  Future<void> setProjectTaskDone(int taskId, bool isDone, String participantName) async {
    final db = await database;
    await db.update('shared_project_tasks', {
      'is_done': isDone ? 1 : 0,
      'completed_by': isDone ? participantName : null,
      'completed_at': isDone ? _now() : null,
      'updated_at': _now(),
    }, where: 'id = ?', whereArgs: [taskId]);
    _notifyChanged();
  }

  Future<void> setProjectTaskDateDone(int taskId, DateTime date, bool isDone, String participantName) async {
    final db = await database;
    final rows = await db.query('shared_project_tasks', where: 'id = ?', whereArgs: [taskId], limit: 1);
    if (rows.isEmpty) return;
    final row = rows.first;
    final dates = <DateTime>[];
    final rawDates = row['due_dates'] as String?;
    if (rawDates != null && rawDates.isNotEmpty) {
      try { dates.addAll((jsonDecode(rawDates) as List).whereType<String>().map(DateTime.parse)); } catch (_) {}
    }
    final completed = <DateTime>[];
    final rawCompleted = row['completed_dates'] as String?;
    if (rawCompleted != null && rawCompleted.isNotEmpty) {
      try { completed.addAll((jsonDecode(rawCompleted) as List).whereType<String>().map(DateTime.parse)); } catch (_) {}
    }
    completed.removeWhere((item) => item.year == date.year && item.month == date.month && item.day == date.day);
    if (isDone) completed.add(DateTime(date.year, date.month, date.day));
    final allDone = dates.isNotEmpty && dates.every((scheduled) => completed.any((item) =>
      item.year == scheduled.year && item.month == scheduled.month && item.day == scheduled.day));
    await db.update('shared_project_tasks', {
      'completed_dates': jsonEncode(completed.map((item) => item.toIso8601String()).toList()),
      'is_done': allDone ? 1 : 0,
      'completed_by': allDone ? participantName : null,
      'completed_at': allDone ? _now() : null,
      'updated_at': _now(),
    }, where: 'id = ?', whereArgs: [taskId]);
    _notifyChanged();
  }

  Future<void> deleteProjectTask(int taskId) async {
    final db = await database;
    await db.update('shared_project_tasks', {
      'is_deleted': 1,
      'updated_at': _now(),
    }, where: 'id = ?', whereArgs: [taskId]);
    _notifyChanged();
  }

  Future<Map<String, dynamic>?> getProjectSnapshot(int projectId) async {
    final db = await database;
    final projectRows = await db.query('shared_projects',
        where: 'id = ?', whereArgs: [projectId], limit: 1);
    if (projectRows.isEmpty) return null;
    final project = Map<String, dynamic>.from(projectRows.first);
    final tasks = await db.query('shared_project_tasks',
        where: 'project_id = ?', whereArgs: [projectId]);
    return {
      'project': project,
      'tasks': tasks.map((row) => Map<String, dynamic>.from(row)).toList(),
    };
  }

  Future<void> prepareWorkspaceOwnerShare() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update('tasks', {'is_shared': 1});
      await txn.update('shared_projects', {'is_workspace_shared': 1});
    });
    await saveSetting('workspace_share_active', '1');
    _notifyChanged();
  }

  Future<void> activateWorkspaceMembership(String workspaceId) async {
    final previousWorkspaceId = await getSetting('workspace_share_id');
    if (previousWorkspaceId != null &&
        previousWorkspaceId.isNotEmpty &&
        previousWorkspaceId != workspaceId) {
      final db = await database;
      await db.transaction((txn) async {
        await txn.update('tasks', {'is_shared': 0});
        await txn.update('shared_projects', {'is_workspace_shared': 0});
      });
    }
    await saveSetting('workspace_share_id', workspaceId);
    await saveSetting('workspace_share_active', '1');
  }

  Future<String> getOrCreateWorkspaceShareId() async {
    final existing = await getSetting('workspace_share_id');
    if (existing != null && existing.isNotEmpty) return existing;
    final created = _uuid.v4();
    await saveSetting('workspace_share_id', created);
    return created;
  }

  Future<Map<String, dynamic>> getWorkspaceSnapshot() async {
    final db = await database;
    final workspaceId = await getOrCreateWorkspaceShareId();
    final personal = await db.query('tasks', where: 'is_shared = 1');
    final projectRows = await db.query('shared_projects', where: 'is_workspace_shared = 1');
    final projectSnapshots = <Map<String, dynamic>>[];
    for (final row in projectRows) {
      final snapshot = await getProjectSnapshot(row['id'] as int);
      if (snapshot != null) projectSnapshots.add(snapshot);
    }
    return {
      'workspace_id': workspaceId,
      'personal_tasks': personal.map((row) => Map<String, dynamic>.from(row)).toList(),
      'task_extras': {
        'subtasks': await db.rawQuery('SELECT s.* FROM task_subtasks s INNER JOIN tasks t ON t.task_uuid = s.task_uuid WHERE t.is_shared = 1'),
        'comments': await db.rawQuery('SELECT c.* FROM task_comments c INNER JOIN tasks t ON t.task_uuid = c.task_uuid WHERE t.is_shared = 1'),
        'activity': await db.rawQuery('SELECT a.* FROM task_activity a INNER JOIN tasks t ON t.task_uuid = a.task_uuid WHERE t.is_shared = 1'),
      },
      'projects': projectSnapshots,
    };
  }

  Future<void> mergeWorkspaceSnapshot(Map<String, dynamic> snapshot) async {
    final remoteId = snapshot['workspace_id'] as String?;
    final localId = await getOrCreateWorkspaceShareId();
    if (remoteId == null || remoteId != localId) {
      throw const FormatException('This update belongs to a different Worklio workspace.');
    }
    final db = await database;
    final remoteTasks = (snapshot['personal_tasks'] as List? ?? const [])
        .whereType<Map>().map((row) => Map<String, dynamic>.from(row));
    await db.transaction((txn) async {
      for (final remote in remoteTasks) {
        final uuid = remote['task_uuid'] as String?;
        if (uuid == null || uuid.isEmpty) continue;
        final local = await txn.query('tasks', where: 'task_uuid = ?', whereArgs: [uuid], limit: 1);
        final values = <String, Object?>{
          'title': remote['title'] ?? '',
          'is_done': remote['is_done'] == 1 || remote['is_done'] == true ? 1 : 0,
          'created_at': remote['created_at'] ?? _now(),
          'due_at': remote['due_at'],
          'due_dates': remote['due_dates'],
          'completed_dates': remote['completed_dates'],
          'reminder_at': remote['reminder_at'],
          'assigned_to': remote['assigned_to'],
          'category': remote['category'] ?? '',
          'priority': remote['priority'] ?? 'normal',
          'recurrence': remote['recurrence'] ?? 'none',
          'recurrence_end': remote['recurrence_end'],
          'created_by': remote['created_by'],
          'completed_by_dates': remote['completed_by_dates'],
          'task_uuid': uuid,
          'updated_at': remote['updated_at'] ?? _now(),
          'is_deleted': remote['is_deleted'] == 1 || remote['is_deleted'] == true ? 1 : 0,
          'is_shared': 1,
        };
        if (local.isEmpty) {
          await txn.insert('tasks', values);
        } else {
          final localUpdated = local.first['updated_at'] as String? ?? '';
          final remoteUpdated = values['updated_at'] as String;
          if (_isRemoteNewer(remoteUpdated, localUpdated)) {
            await txn.update('tasks', values, where: 'task_uuid = ?', whereArgs: [uuid]);
          } else {
            await txn.update('tasks', {'is_shared': 1}, where: 'task_uuid = ?', whereArgs: [uuid]);
          }
        }
      }
    });
    final rawExtras = snapshot['task_extras'];
    if (rawExtras is Map) {
      await db.transaction((txn) async {
        const extraTables = {
          'subtasks': 'task_subtasks',
          'comments': 'task_comments',
          'activity': 'task_activity',
        };
        const columns = {
          'subtasks': ['item_uuid', 'task_uuid', 'title', 'is_done', 'position', 'created_at', 'updated_at', 'is_deleted'],
          'comments': ['item_uuid', 'task_uuid', 'author', 'body', 'created_at', 'updated_at', 'is_deleted'],
          'activity': ['item_uuid', 'task_uuid', 'actor', 'action', 'details', 'created_at'],
        };
        for (final entry in extraTables.entries) {
          final remoteRows = (rawExtras[entry.key] as List? ?? const [])
              .whereType<Map>()
              .map((row) => Map<String, dynamic>.from(row));
          for (final remote in remoteRows) {
            final itemUuid = remote['item_uuid'] as String?;
            final taskUuid = remote['task_uuid'] as String?;
            if (itemUuid == null || itemUuid.isEmpty || taskUuid == null || taskUuid.isEmpty) continue;
            final localRows = await txn.query(entry.value,
                where: 'item_uuid = ?', whereArgs: [itemUuid], limit: 1);
            final values = <String, Object?>{
              for (final column in columns[entry.key]!)
                if (remote.containsKey(column)) column: remote[column],
            };
            if (localRows.isEmpty) {
              await txn.insert(entry.value, values, conflictAlgorithm: ConflictAlgorithm.ignore);
            } else if (entry.key != 'activity') {
              final localUpdated = localRows.first['updated_at'] as String? ?? '';
              final remoteUpdated = values['updated_at'] as String? ?? '';
              if (_isRemoteNewer(remoteUpdated, localUpdated)) {
                await txn.update(entry.value, values,
                    where: 'item_uuid = ?', whereArgs: [itemUuid]);
              }
            }
          }
        }
      });
    }
    final projects = (snapshot['projects'] as List? ?? const []).whereType<Map>();
    for (final project in projects) {
      await mergeProjectSnapshot(Map<String, dynamic>.from(project));
    }
    _notifyRemoteChanged();
  }

  Future<int> mergeProjectSnapshot(Map<String, dynamic> snapshot) async {
    final remoteProject = Map<String, dynamic>.from(snapshot['project'] as Map);
    final shareId = remoteProject['share_id'] as String?;
    if (shareId == null || shareId.isEmpty) {
      throw const FormatException('Shared project has no invitation identifier.');
    }

    final db = await database;
    return db.transaction((txn) async {
      final localProjects = await txn.query('shared_projects',
          where: 'share_id = ?', whereArgs: [shareId], limit: 1);
      int projectId;
      if (localProjects.isEmpty) {
        projectId = await txn.insert('shared_projects', {
          'name': remoteProject['name'] ?? 'Shared project',
          'created_at': remoteProject['created_at'] ?? _now(),
          'updated_at': remoteProject['updated_at'] ?? _now(),
          'share_id': shareId,
          'is_deleted': remoteProject['is_deleted'] == 1 || remoteProject['is_deleted'] == true ? 1 : 0,
          'is_workspace_shared': 1,
        });
      } else {
        projectId = localProjects.first['id'] as int;
        await txn.update('shared_projects', {'is_workspace_shared': 1},
            where: 'id = ?', whereArgs: [projectId]);
        final localUpdated = localProjects.first['updated_at'] as String? ?? '';
        final remoteUpdated = remoteProject['updated_at'] as String? ?? '';
        if (_isRemoteNewer(remoteUpdated, localUpdated)) {
          await txn.update('shared_projects', {
            'name': remoteProject['name'] ?? localProjects.first['name'],
            'updated_at': remoteUpdated,
            'is_deleted': remoteProject['is_deleted'] == 1 || remoteProject['is_deleted'] == true ? 1 : 0,
            'is_workspace_shared': 1,
          }, where: 'id = ?', whereArgs: [projectId]);
        }
      }

      final remoteTasks = (snapshot['tasks'] as List? ?? const [])
          .whereType<Map>()
          .map((task) => Map<String, dynamic>.from(task));
      for (final remote in remoteTasks) {
        final taskUuid = remote['task_uuid'] as String?;
        if (taskUuid == null || taskUuid.isEmpty) continue;
        final localRows = await txn.query('shared_project_tasks',
            where: 'task_uuid = ?', whereArgs: [taskUuid], limit: 1);
        final values = <String, Object?>{
          'project_id': projectId,
          'task_uuid': taskUuid,
          'title': remote['title'] ?? '',
          'is_done': remote['is_done'] == 1 || remote['is_done'] == true ? 1 : 0,
          'created_at': remote['created_at'] ?? _now(),
          'created_by': remote['created_by'],
          'completed_by': remote['completed_by'],
          'completed_at': remote['completed_at'],
          'due_dates': remote['due_dates'],
          'completed_dates': remote['completed_dates'],
          'assigned_to': remote['assigned_to'],
          'category': remote['category'] ?? '',
          'priority': remote['priority'] ?? 'normal',
          'recurrence': remote['recurrence'] ?? 'none',
          'recurrence_end': remote['recurrence_end'],
          'updated_at': remote['updated_at'] ?? _now(),
          'is_deleted': remote['is_deleted'] == 1 || remote['is_deleted'] == true ? 1 : 0,
        };
        if (localRows.isEmpty) {
          await txn.insert('shared_project_tasks', values);
        } else {
          final localUpdated = localRows.first['updated_at'] as String? ?? '';
          final remoteUpdated = values['updated_at'] as String;
          if (_isRemoteNewer(remoteUpdated, localUpdated)) {
            await txn.update('shared_project_tasks', values,
                where: 'task_uuid = ?', whereArgs: [taskUuid]);
          }
        }
      }
      return projectId;
    });
  }
}
