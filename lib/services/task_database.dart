import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../models/planly_task.dart';

class TaskDatabase {
  TaskDatabase._();

  static final TaskDatabase instance = TaskDatabase._();
  static const _databaseName = 'planly.db';
  static const _databaseVersion = 2;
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
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE tasks ADD COLUMN reminder_at TEXT');
        }
      },
    );

    return _database!;
  }

  Future<List<PlanlyTask>> getTasks() async {
    final db = await database;
    final rows = await db.query(
      'tasks',
      orderBy: 'is_done ASC, created_at DESC',
    );
    return rows.map(PlanlyTask.fromMap).toList();
  }

  Future<PlanlyTask> addTask(
    String title, {
    DateTime? dueAt,
    DateTime? reminderAt,
  }) async {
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
    await db.update(
      'tasks',
      task.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [task.id],
    );
  }

  Future<void> clearAllTasks() async {
    final db = await database;
    await db.delete('tasks');
  }

  Future<void> deleteTask(int id) async {
    final db = await database;
    await db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }
}
