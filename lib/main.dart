import 'package:flutter/material.dart';

import 'models/planly_task.dart';
import 'services/task_database.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PlanlyApp());
}

class PlanlyApp extends StatelessWidget {
  const PlanlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Planly',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF8F7FC),
      ),
      home: const PlannerHomePage(),
    );
  }
}

class PlannerHomePage extends StatefulWidget {
  const PlannerHomePage({super.key});

  @override
  State<PlannerHomePage> createState() => _PlannerHomePageState();
}

class _PlannerHomePageState extends State<PlannerHomePage> {
  final _database = TaskDatabase.instance;
  List<PlanlyTask> _tasks = [];
  bool _isLoading = true;
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    try {
      final tasks = await _database.getTasks();
      if (!mounted) return;
      setState(() {
        _tasks = tasks;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load tasks: $error')),
      );
    }
  }

  Future<void> _addTask() async {
    final controller = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New task'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'What needs to be done?',
          ),
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Add task'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (title == null || title.isEmpty) return;
    final task = await _database.addTask(title);
    if (!mounted) return;
    setState(() => _tasks.insert(0, task));
  }

  Future<void> _toggleTask(PlanlyTask task, bool isDone) async {
    final updated = task.copyWith(isDone: isDone);
    await _database.updateTask(updated);
    if (!mounted) return;
    setState(() {
      _tasks = _tasks
          .map((item) => item.id == task.id ? updated : item)
          .toList()
        ..sort((a, b) {
          if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
          return b.createdAt.compareTo(a.createdAt);
        });
    });
  }

  Future<void> _deleteTask(PlanlyTask task) async {
    if (task.id == null) return;
    await _database.deleteTask(task.id!);
    if (!mounted) return;
    setState(() => _tasks.removeWhere((item) => item.id == task.id));
  }

  @override
  Widget build(BuildContext context) {
    final completed = _tasks.where((task) => task.isDone).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Planly',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.5),
        ),
        actions: [
          IconButton(
            tooltip: 'Profile',
            onPressed: () {},
            icon: const CircleAvatar(
              radius: 16,
              child: Icon(Icons.person_outline, size: 19),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
                children: [
                  Text(
                    'YOUR DAY, IN CONTROL',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          letterSpacing: 1.4,
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Make room for\nwhat matters.',
                    style:
                        Theme.of(context).textTheme.headlineLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              height: 1.08,
                            ),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6750A4), Color(0xFF8975C5)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'TODAY’S PROGRESS',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                  letterSpacing: 1.1,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '$completed of ${_tasks.length} tasks completed',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 12),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: _tasks.isEmpty
                                      ? 0
                                      : completed / _tasks.length,
                                  minHeight: 7,
                                  backgroundColor: Colors.white30,
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Icon(
                          Icons.auto_awesome_rounded,
                          color: Colors.white,
                          size: 38,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'My tasks',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      TextButton.icon(
                        onPressed: _addTask,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Add new'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_tasks.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Text('No tasks yet. Add your first one!'),
                      ),
                    )
                  else
                    ..._tasks.map(
                      (task) => Card(
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 10),
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: CheckboxListTile(
                          value: task.isDone,
                          onChanged: (value) =>
                              _toggleTask(task, value ?? false),
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(
                            task.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              decoration: task.isDone
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: task.isDone ? Colors.grey : null,
                            ),
                          ),
                          secondary: IconButton(
                            tooltip: 'Delete task',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _deleteTask(task),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 18),
                  Text(
                    'Plan together',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    elevation: 0,
                    color: const Color(0xFFEDE8F8),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Colors.white,
                        child: Icon(Icons.group_outlined),
                      ),
                      title: const Text(
                        'Shared lists',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Plan with friends, family or your team',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Shared lists are coming in a later step.',
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addTask,
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) {
          setState(() => _selectedTab = index);
          if (index != 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('This section is coming soon.')),
            );
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.check_circle_outline),
            label: 'Tasks',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            label: 'Calendar',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            label: 'Shared',
          ),
        ],
      ),
    );
  }
}
