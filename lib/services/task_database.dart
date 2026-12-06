import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../models/planly_task.dart';

class TaskDatabase {
  TaskDatabase._();

  static final TaskDatabase instance = TaskDatabase._();
  static const _databaseName = 'planly.db';
  static const _databaseVersion = 1;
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
            due_at TEXT
          )
        ''');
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

  Future<PlanlyTask> addTask(String title, {DateTime? dueAt}) async {
    final db = await database;
    final task = PlanlyTask(
      title: title,
      createdAt: DateTime.now(),
      dueAt: dueAt,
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

  Future<void> deleteTask(int id) async {
    final db = await database;
    await db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }
}
