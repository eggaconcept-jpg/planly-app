import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../models/planly_task.dart';

class TaskDatabase {
  TaskDatabase._();

  static final TaskDatabase instance = TaskDatabase._();
  static const _databaseName = 'planly.db';
  static const _databaseVersion = 4;
  Database? _database;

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
            reminder_at TEXT
          )
        ''');
        await _createProjectTables(db);
        await _createSettingsTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE tasks ADD COLUMN reminder_at TEXT');
        }
        if (oldVersion < 3) {
          await _createProjectTables(db);
        }
        if (oldVersion < 4) {
          await db.execute('ALTER TABLE shared_project_tasks ADD COLUMN created_by TEXT');
          await db.execute('ALTER TABLE shared_project_tasks ADD COLUMN completed_by TEXT');
          await db.execute('ALTER TABLE shared_project_tasks ADD COLUMN completed_at TEXT');
          await _createSettingsTable(db);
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
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE shared_project_tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        project_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        is_done INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        FOREIGN KEY(project_id) REFERENCES shared_projects(id) ON DELETE CASCADE
      )
    ''');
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

  Future<List<PlanlyTask>> getTasks() async {
    final db = await database;
    final rows = await db.query('tasks', orderBy: 'is_done ASC, created_at DESC');
    return rows.map(PlanlyTask.fromMap).toList();
  }

  Future<PlanlyTask> addTask(String title, {DateTime? dueAt, DateTime? reminderAt}) async {
    final db = await database;
    final task = PlanlyTask(
      title: title,
      createdAt: DateTime.now(),
      dueAt: dueAt,
      reminderAt: reminderAt,
    );
    final id = await db.insert('tasks', task.toMap());
    return task.copyWith(id: id);
  }

  Future<void> updateTask(PlanlyTask task) async {
    if (task.id == null) return;
    final db = await database;
    await db.update('tasks', task.toMap()..remove('id'),
        where: 'id = ?', whereArgs: [task.id]);
  }

  Future<void> clearAllTasks() async {
    final db = await database;
    await db.delete('tasks');
  }

  Future<void> deleteTask(int id) async {
    final db = await database;
    await db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, Object?>>> getSharedProjects() async {
    final db = await database;
    return db.query('shared_projects', orderBy: 'created_at DESC');
  }

  Future<int> addSharedProject(String name) async {
    final db = await database;
    return db.insert('shared_projects', {
      'name': name,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> deleteSharedProject(int id) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('shared_project_tasks', where: 'project_id = ?', whereArgs: [id]);
      await txn.delete('shared_projects', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<List<Map<String, Object?>>> getProjectTasks(int projectId) async {
    final db = await database;
    return db.query('shared_project_tasks',
        where: 'project_id = ?', whereArgs: [projectId], orderBy: 'created_at DESC');
  }

  Future<int> addProjectTask(int projectId, String title, String createdBy) async {
    final db = await database;
    return db.insert('shared_project_tasks', {
      'project_id': projectId,
      'title': title,
      'is_done': 0,
      'created_at': DateTime.now().toIso8601String(),
      'created_by': createdBy,
    });
  }

  Future<void> setProjectTaskDone(int taskId, bool isDone, String participantName) async {
    final db = await database;
    await db.update('shared_project_tasks', {
      'is_done': isDone ? 1 : 0,
      'completed_by': isDone ? participantName : null,
      'completed_at': isDone ? DateTime.now().toIso8601String() : null,
    }, where: 'id = ?', whereArgs: [taskId]);
  }

  Future<void> deleteProjectTask(int taskId) async {
    final db = await database;
    await db.delete('shared_project_tasks', where: 'id = ?', whereArgs: [taskId]);
  }
}
