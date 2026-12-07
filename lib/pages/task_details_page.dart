import 'dart:async';

import 'package:flutter/material.dart';

import '../models/planly_task.dart';
import '../services/task_database.dart';

/// Task details for the local-first planner. Shared workspace tasks synchronize
/// checklist steps, comments and activity through the workspace snapshot.
class TaskDetailsPage extends StatefulWidget {
  const TaskDetailsPage({super.key, required this.task});

  final PlanlyTask task;

  @override
  State<TaskDetailsPage> createState() => _TaskDetailsPageState();
}

class _TaskDetailsPageState extends State<TaskDetailsPage> {
  final _db = TaskDatabase.instance;
  final _subtaskController = TextEditingController();
  final _commentController = TextEditingController();
  List<Map<String, Object?>> _subtasks = [];
  List<Map<String, Object?>> _comments = [];
  List<Map<String, Object?>> _activity = [];
  bool _loading = true;
  StreamSubscription<void>? _remoteChanges;

  @override
  void initState() {
    super.initState();
    _remoteChanges = _db.remoteChanges.listen((_) => _load());
    _load();
  }

  @override
  void dispose() {
    _remoteChanges?.cancel();
    _subtaskController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final id = widget.task.id;
    if (id == null) return;
    final values = await Future.wait([
      _db.getTaskSubtasks(id),
      _db.getTaskComments(id),
      _db.getTaskActivity(id),
    ]);
    if (!mounted) return;
    setState(() {
      _subtasks = values[0];
      _comments = values[1];
      _activity = values[2];
      _loading = false;
    });
  }

  Future<void> _addSubtask() async {
    final title = _subtaskController.text.trim();
    if (title.isEmpty || widget.task.id == null) return;
    await _db.addTaskSubtask(widget.task.id!, title);
    _subtaskController.clear();
    await _load();
  }

  Future<void> _addComment() async {
    final body = _commentController.text.trim();
    if (body.isEmpty || widget.task.id == null) return;
    final author = await _db.getParticipantName() ?? 'You';
    await _db.addTaskComment(widget.task.id!, author, body);
    _commentController.clear();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isRo = Localizations.localeOf(context).languageCode == 'ro';
    final done = _subtasks.where((item) => item['is_done'] == 1).length;
    return Scaffold(
      appBar: AppBar(
        title: Text(isRo ? 'Detalii sarcină' : 'Task details'),
        actions: [
          IconButton(
            tooltip: isRo ? 'Reîmprospătează' : 'Refresh',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF5264F5), Color(0xFF8A72F8)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.task_alt_rounded, color: Colors.white, size: 28),
                      const SizedBox(height: 12),
                      Text(widget.task.title,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          )),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _pill(widget.task.priority.toUpperCase()),
                          if (widget.task.category.isNotEmpty) _pill(widget.task.category),
                          if (widget.task.assignedTo?.isNotEmpty == true)
                            _pill('Assigned: ${widget.task.assignedTo}'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                _sectionTitle(isRo ? 'Listă de verificare' : 'Checklist', isRo ? '${done}/${_subtasks.length} finalizate' : '${done}/${_subtasks.length} completed'),
                if (_subtasks.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(isRo ? 'Împarte sarcina în pași mai mici.' : 'Break this task into smaller steps.'),
                  ),
                ..._subtasks.map((item) {
                  final isDone = item['is_done'] == 1;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 6),
                    child: CheckboxListTile(
                      value: isDone,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(item['title'] as String,
                          style: TextStyle(
                            decoration: isDone ? TextDecoration.lineThrough : null,
                            color: isDone ? Colors.grey : null,
                          )),
                      secondary: IconButton(
                        tooltip: isRo ? 'Șterge pasul' : 'Delete step',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () async {
                          await _db.deleteTaskSubtask(item['id'] as int);
                          await _load();
                        },
                      ),
                      onChanged: (value) async {
                        await _db.setTaskSubtaskDone(item['id'] as int, value ?? false);
                        await _load();
                      },
                    ),
                  );
                }),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _subtaskController,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: isRo ? 'Adaugă un pas...' : 'Add a step...',
                          prefixIcon: const Icon(Icons.add_task_rounded),
                        ),
                        onSubmitted: (_) => _addSubtask(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _addSubtask,
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _sectionTitle(isRo ? 'Comentarii' : 'Comments', '${_comments.length}'),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _commentController,
                        minLines: 1,
                        maxLines: 4,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: isRo ? 'Scrie un comentariu...' : 'Write a comment...',
                          prefixIcon: const Icon(Icons.chat_bubble_outline_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _addComment,
                      icon: const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_comments.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(isRo ? 'Nu există comentarii încă.' : 'No comments yet.'),
                  ),
                ..._comments.map((comment) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text((comment['author'] as String).isEmpty
                          ? '?'
                          : (comment['author'] as String)[0].toUpperCase()),
                    ),
                    title: Text(comment['author'] as String,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(comment['body'] as String),
                    trailing: IconButton(
                      tooltip: isRo ? 'Șterge comentariul' : 'Delete comment',
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () async {
                        await _db.deleteTaskComment(comment['id'] as int);
                        await _load();
                      },
                    ),
                  ),
                )),
                const SizedBox(height: 24),
                _sectionTitle(isRo ? 'Activitate' : 'Activity', isRo ? '${_activity.length} evenimente' : '${_activity.length} events'),
                if (_activity.isEmpty)
                  Text(isRo ? 'Activitatea sarcinii va apărea aici.' : 'Task activity will appear here.'),
                ..._activity.map((event) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    radius: 16,
                    child: Icon(Icons.bolt_rounded, size: 16),
                  ),
                  title: Text((event['action'] as String).replaceAll('_', ' ')),
                  subtitle: Text([
                    event['actor'] as String,
                    if ((event['details'] as String?)?.isNotEmpty == true)
                      event['details'] as String,
                    event['created_at'] as String,
                  ].join(' • ')),
                )),
                const SizedBox(height: 12),
                Text(
                  (isRo ? 'Pentru sarcinile dintr-un spațiu partajat, pașii, comentariile și activitatea se sincronizează cu ceilalți membri. ' : 'For tasks in a shared workspace, checklist steps, comments and activity sync with other members. ') +
                  (isRo ? 'Fișierele atașate rămân stocate local pe acest dispozitiv.' : 'Attached files remain stored locally on this device.'),
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
    );
  }

  Widget _sectionTitle(String title, String trailing) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Text(title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    )),
            const Spacer(),
            Text(trailing, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      );

  Widget _pill(String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            )),
      );
}
