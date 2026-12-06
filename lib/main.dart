import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:share_plus/share_plus.dart';

import 'l10n/app_strings.dart';
import 'models/planly_task.dart';
import 'services/task_database.dart';
import 'services/notification_service.dart';
import 'services/peer_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const PlanlyApp());
}

final GlobalKey<NavigatorState> planlyNavigatorKey = GlobalKey<NavigatorState>();

class PlanlyApp extends StatefulWidget {
  const PlanlyApp({super.key});

  @override
  State<PlanlyApp> createState() => _PlanlyAppState();
}

class _PlanlyAppState extends State<PlanlyApp> {
  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    _linkSubscription = _appLinks.uriLinkStream.listen(_handleIncomingLink);
  }

  Future<void> _handleIncomingLink(Uri uri) async {
    if (uri.scheme != 'planly' || uri.host != 'join' || uri.pathSegments.isEmpty) return;
    final shareId = uri.pathSegments.first;
    if (!RegExp(r'^[A-Za-z0-9_-]{20,80}

class PlannerHomePage extends StatefulWidget {
  const PlannerHomePage({super.key});

  @override
  State<PlannerHomePage> createState() => _PlannerHomePageState();
}

class _PlannerHomePageState extends State<PlannerHomePage> {
  final _database = TaskDatabase.instance;
  List<PlanlyTask> _tasks = [];
  bool _isLoading = true;
  List<Map<String, Object?>> _sharedProjects = [];
  int _selectedTab = 0;
  DateTime _visibleMonth = DateUtils.dateOnly(DateTime.now());
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());

  @override
  void initState() {
    super.initState();
    _initializeNotifications();
    _loadTasks();
    _loadSharedProjects();
  }

  Future<void> _initializeNotifications() async {
    try {
      await NotificationService.instance.initialize();
      final tasks = await _database.getTasks();
      for (final task in tasks) {
        if (!task.isDone &&
            task.id != null &&
            task.reminderAt != null &&
            task.reminderAt!.isAfter(DateTime.now())) {
          await NotificationService.instance.scheduleReminder(
            id: task.id!,
            taskTitle: task.title,
            reminderAt: task.reminderAt!,
          );
        }
      }
    } catch (error) {
      // The planner remains usable if notification permission is unavailable.
    }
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
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (title == null || title.isEmpty || !mounted) return;

    final addDueDate = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add a due date?'),
        content: const Text('Would you like to schedule this task in your calendar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Choose date'),
          ),
        ],
      ),
    );

    DateTime? dueAt;
    DateTime? reminderAt;
    if (addDueDate == true && mounted) {
      dueAt = await showDatePicker(
        context: context,
        initialDate: _selectedDate,
        firstDate: DateTime(2020),
        lastDate: DateTime(2100),
      );
      if (dueAt != null && mounted) {
        final wantsReminder = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Set a reminder?'),
            content: const Text('Choose a time to receive a notification on this device.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('No reminder'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Choose time'),
              ),
            ],
          ),
        );
        if (wantsReminder == true && mounted) {
          final reminderTime = await showTimePicker(
            context: context,
            initialTime: const TimeOfDay(hour: 9, minute: 0),
          );
          if (reminderTime != null) {
            reminderAt = DateTime(
              dueAt.year,
              dueAt.month,
              dueAt.day,
              reminderTime.hour,
              reminderTime.minute,
            );
            if (!reminderAt.isAfter(DateTime.now())) {
              reminderAt = null;
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Choose a future reminder time.')),
                );
              }
            }
          }
        }
      }
    }

    final task = await _database.addTask(
      title,
      dueAt: dueAt,
      reminderAt: reminderAt,
    );
    if (task.id != null && task.reminderAt != null) {
      final permissionGranted =
          await NotificationService.instance.requestPermission();
      if (permissionGranted) {
        await NotificationService.instance.scheduleReminder(
          id: task.id!,
          taskTitle: task.title,
          reminderAt: task.reminderAt!,
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Enable notifications in your device settings to receive reminders.'),
          ),
        );
      }
    }
    if (!mounted) return;
    setState(() {
      _tasks.insert(0, task);
      if (dueAt != null) {
        _selectedDate = DateUtils.dateOnly(dueAt);
        _visibleMonth = DateTime(dueAt.year, dueAt.month);
        _selectedTab = 1;
      }
    });
  }

  Future<void> _toggleTask(PlanlyTask task, bool isDone) async {
    final updated = task.copyWith(isDone: isDone);
    await _database.updateTask(updated);
    if (task.id != null) {
      if (isDone) {
        await NotificationService.instance.cancelReminder(task.id!);
      } else if (task.reminderAt != null) {
        await NotificationService.instance.scheduleReminder(
          id: task.id!,
          taskTitle: task.title,
          reminderAt: task.reminderAt!,
        );
      }
    }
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
    await NotificationService.instance.cancelReminder(task.id!);
    if (!mounted) return;
    setState(() => _tasks.removeWhere((item) => item.id == task.id));
  }

  String _dateLabel(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}';
  }

  String _monthLabel(DateTime date) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  Widget _buildTaskCard(PlanlyTask task) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: CheckboxListTile(
        value: task.isDone,
        onChanged: (value) => _toggleTask(task, value ?? false),
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(
          task.title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            decoration: task.isDone ? TextDecoration.lineThrough : null,
            color: task.isDone ? Colors.grey : null,
          ),
        ),
        subtitle: task.dueAt == null
            ? null
            : Text('Due ${_dateLabel(task.dueAt!)}'),
        secondary: IconButton(
          tooltip: 'Delete task',
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _deleteTask(task),
        ),
      ),
    );
  }

  Widget _buildTasksPage() {
    final completed = _tasks.where((task) => task.isDone).length;
    return ListView(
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
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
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
                      'YOUR PROGRESS',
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
                        value: _tasks.isEmpty ? 0 : completed / _tasks.length,
                        minHeight: 7,
                        backgroundColor: Colors.white30,
                        valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 38),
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
            child: Center(child: Text('No tasks yet. Add your first one!')),
          )
        else
          ..._tasks.map(_buildTaskCard),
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
            title: const Text('Shared lists', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Plan with friends, family or your team'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => setState(() => _selectedTab = 2),
          ),
        ),
      ],
    );
  }

  Widget _buildCalendarPage() {
    final firstDay = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final daysInMonth = DateUtils.getDaysInMonth(_visibleMonth.year, _visibleMonth.month);
    final mondayOffset = firstDay.weekday - 1;
    final cellCount = ((mondayOffset + daysInMonth + 6) ~/ 7) * 7;
    final selectedTasks = _tasks.where((task) {
      if (task.dueAt == null) return false;
      return DateUtils.isSameDay(task.dueAt, _selectedDate);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      children: [
        Text(
          'YOUR SCHEDULE',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                letterSpacing: 1.4,
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          'Calendar',
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 20),
        Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () => setState(() {
                        _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month - 1);
                      }),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text(
                      _monthLabel(_visibleMonth),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    IconButton(
                      onPressed: () => setState(() {
                        _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1);
                      }),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    'M', 'T', 'W', 'T', 'F', 'S', 'S'
                  ].map((day) => Expanded(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(day, style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  )).toList(),
                ),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: cellCount,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 5,
                    crossAxisSpacing: 5,
                  ),
                  itemBuilder: (context, index) {
                    final dayNumber = index - mondayOffset + 1;
                    if (dayNumber < 1 || dayNumber > daysInMonth) {
                      return const SizedBox.shrink();
                    }
                    final date = DateTime(_visibleMonth.year, _visibleMonth.month, dayNumber);
                    final isSelected = DateUtils.isSameDay(date, _selectedDate);
                    final isToday = DateUtils.isSameDay(date, DateTime.now());
                    final hasTasks = _tasks.any((task) =>
                      task.dueAt != null && DateUtils.isSameDay(task.dueAt, date));
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => _selectedDate = date),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected ? Theme.of(context).colorScheme.primary : null,
                          borderRadius: BorderRadius.circular(12),
                          border: isToday && !isSelected
                              ? Border.all(color: Theme.of(context).colorScheme.primary)
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$dayNumber',
                              style: TextStyle(
                                fontWeight: isSelected || isToday ? FontWeight.w800 : FontWeight.w500,
                                color: isSelected ? Colors.white : null,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: hasTasks
                                    ? (isSelected ? Colors.white : Theme.of(context).colorScheme.primary)
                                    : Colors.transparent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _dateLabel(_selectedDate) + ' · ' + _monthLabel(_selectedDate),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            TextButton.icon(
              onPressed: _addTask,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add task'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (selectedTasks.isEmpty)
          const Card(
            elevation: 0,
            child: Padding(
              padding: EdgeInsets.all(22),
              child: Center(child: Text('No tasks scheduled for this day.')),
            ),
          )
        else
          ...selectedTasks.map(_buildTaskCard),
      ],
    );
  }

  Future<void> _loadSharedProjects() async {
    try {
      final projects = await _database.getSharedProjects();
      if (!mounted) return;
      setState(() => _sharedProjects = projects);
    } catch (_) {
      // Personal planning remains available if project storage fails.
    }
  }

  Future<void> _createSharedProject() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New shared project'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Project name'),
          textCapitalization: TextCapitalization.sentences,
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty) return;
    await _database.addSharedProject(name);
    await _loadSharedProjects();
  }

  Future<void> _configureSignaling() async {
    final current = await _database.getSetting('signaling_url') ?? '';
    final controller = TextEditingController(text: current);
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Connection service'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Enter the HTTPS address of the Planly signaling Worker. It forwards connection setup only; project data stays on devices.'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(hintText: 'https://your-worker.workers.dev'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null) return;
    if (value.isEmpty) {
      await _database.saveSetting('signaling_url', '');
      return;
    }
    final uri = Uri.tryParse(value);
    if (uri == null || !['https', 'http'].contains(uri.scheme) || uri.host.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid HTTPS address.')),
      );
      return;
    }
    await _database.saveSetting('signaling_url', '${uri.scheme}://${uri.authority}');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Connection service saved on this device.')),
      );
    }
  }

  Widget _buildSharedPage() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      children: [
        Text('TOGETHER IS BETTER',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              letterSpacing: 1.4,
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w700,
            )),
        const SizedBox(height: 8),
        Text('Shared projects',
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text('Projects stay on your device. Invite people by link and sync changes directly between connected devices.'),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _configureSignaling,
          icon: const Icon(Icons.settings_ethernet),
          label: const Text('Connection settings'),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _createSharedProject,
          icon: const Icon(Icons.add),
          label: const Text('Create project'),
        ),
        const SizedBox(height: 16),
        if (_sharedProjects.isEmpty)
          const Card(
            elevation: 0,
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(children: [
                Icon(Icons.folder_open_outlined, size: 44),
                SizedBox(height: 12),
                Text('No projects yet', style: TextStyle(fontWeight: FontWeight.w700)),
                SizedBox(height: 6),
                Text('Create your first project. It will be saved locally on this phone.',
                    textAlign: TextAlign.center),
              ]),
            ),
          )
        else
          ..._sharedProjects.map((project) {
            final id = project['id'] as int;
            return Card(
              elevation: 0,
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.folder_outlined)),
                title: Text(project['name'] as String,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Open project · Invite participants'),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => SharedProjectPage(
                  database: _database,
                  projectId: id,
                  projectName: project['name'] as String,
                ),
              )),
              trailing: IconButton(
                  tooltip: 'Delete project',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    await _database.deleteSharedProject(id);
                    await _loadSharedProjects();
                  },
                ),
              ),
            );
          }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [_buildTasksPage(), _buildCalendarPage(), _buildSharedPage()];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Planly', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.5)),
        actions: [
          const CircleAvatar(radius: 16, child: Icon(Icons.person_outline, size: 19)),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: _isLoading ? const Center(child: CircularProgressIndicator()) : pages[_selectedTab],
      ),
      floatingActionButton: _selectedTab == 2
          ? null
          : FloatingActionButton(onPressed: _addTask, child: const Icon(Icons.add)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) => setState(() => _selectedTab = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.check_circle_outline), label: 'Tasks'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), label: 'Calendar'),
          NavigationDestination(icon: Icon(Icons.people_outline), label: 'Shared'),
        ],
      ),
    );
  }
}


class SharedProjectPage extends StatefulWidget {
  const SharedProjectPage({
    super.key,
    required this.database,
    required this.projectId,
    required this.projectName,
  });

  final TaskDatabase database;
  final int projectId;
  final String projectName;

  @override
  State<SharedProjectPage> createState() => _SharedProjectPageState();
}

class _SharedProjectPageState extends State<SharedProjectPage> {
  List<Map<String, Object?>> _tasks = [];
  String? _participantName;
  bool _loading = true;
  PlanlyPeerService? _peerService;
  StreamSubscription<Map<String, dynamic>>? _peerMessageSubscription;
  StreamSubscription<String>? _peerEventSubscription;
  String _connectionStatus = 'Connecting to project...';

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    var name = await widget.database.getParticipantName();
    if (name == null || name.trim().isEmpty) {
      name = await _askForName();
      if (name == null || name.trim().isEmpty) {
        if (mounted) setState(() => _loading = false);
        return;
      }
      await widget.database.saveParticipantName(name.trim());
    }
    await _loadTasks();
    if (!mounted) return;
    setState(() {
      _participantName = name!.trim();
      _loading = false;
    });
    await _connectToProject();
  }

  Future<void> _connectToProject() async {
    final endpoint = await widget.database.getSetting('signaling_url');
    final shareId = await widget.database.getProjectShareId(widget.projectId);
    if (endpoint == null || endpoint.isEmpty || shareId == null) {
      if (mounted) setState(() => _connectionStatus = 'Set up the connection service to enable live sharing.');
      return;
    }
    final service = PlanlyPeerService(signalingBaseUrl: endpoint);
    _peerService = service;
    _peerMessageSubscription = service.messages.listen((packet) async {
      if (packet['type'] != 'snapshot' || packet['snapshot'] is! Map) return;
      final snapshot = Map<String, dynamic>.from(packet['snapshot'] as Map);
      final project = snapshot['project'];
      if (project is! Map || project['share_id'] != shareId) return;
      try {
        await widget.database.mergeProjectSnapshot(snapshot);
        await _loadTasks();
      } catch (_) {
        if (mounted) setState(() => _connectionStatus = 'Could not merge a project update.');
      }
    });
    _peerEventSubscription = service.peerEvents.listen((event) {
      if (event.startsWith('data-open:')) {
        unawaited(_broadcastSnapshot());
      } else if (mounted) {
        setState(() => _connectionStatus = event);
      }
    });
    try {
      await service.joinRoom(shareId);
      if (mounted) setState(() => _connectionStatus = 'Connected to invitation room; waiting for peers.');
    } catch (error) {
      if (mounted) setState(() => _connectionStatus = 'Connection unavailable: $error');
    }
  }

  Future<void> _broadcastSnapshot() async {
    final service = _peerService;
    if (service == null) return;
    final snapshot = await widget.database.getProjectSnapshot(widget.projectId);
    if (snapshot != null) {
      await service.sendProjectPacket({'type': 'snapshot', 'snapshot': snapshot});
    }
  }

  Future<void> _shareProject() async {
    final shareId = await widget.database.getProjectShareId(widget.projectId);
    final relay = await widget.database.getSetting('signaling_url');
    if (shareId == null) return;
    if (relay == null || relay.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Set up the connection service before inviting participants.')),
        );
      }
      return;
    }
    final link = Uri(
      scheme: 'planly',
      host: 'join',
      pathSegments: [shareId],
      queryParameters: {'name': widget.projectName, 'relay': relay},
    );
    await SharePlus.instance.share(
      ShareParams(text: 'Join my Planly project: $link'),
    );
  }

  Future<String?> _askForName() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Your name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'How should others see you?'),
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _loadTasks() async {
    final tasks = await widget.database.getProjectTasks(widget.projectId);
    if (!mounted) return;
    setState(() => _tasks = tasks);
  }

  Future<void> _addTask() async {
    final name = _participantName;
    if (name == null) return;
    final controller = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add project task'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Task description'),
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Add task'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (title == null || title.isEmpty) return;
    await widget.database.addProjectTask(widget.projectId, title, name);
    await _loadTasks();
    await _broadcastSnapshot();
  }

  Future<void> _toggleTask(Map<String, Object?> task, bool done) async {
    final name = _participantName;
    if (name == null) return;
    await widget.database.setProjectTaskDone(task['id'] as int, done, name);
    await _loadTasks();
    await _broadcastSnapshot();
  }

  Future<void> _changeName() async {
    final controller = TextEditingController(text: _participantName ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change your display name'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty) return;
    await widget.database.saveParticipantName(name);
    if (!mounted) return;
    setState(() => _participantName = name);
  }

  @override
  void dispose() {
    _peerMessageSubscription?.cancel();
    _peerEventSubscription?.cancel();
    if (_peerService != null) unawaited(_peerService!.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.projectName),
        actions: [
          IconButton(
            tooltip: 'Share project invitation',
            onPressed: _shareProject,
            icon: const Icon(Icons.share_outlined),
          ),
          IconButton(
            tooltip: 'Change display name',
            onPressed: _changeName,
            icon: const Icon(Icons.person_outline),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _participantName == null ? null : _addTask,
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _participantName == null
              ? const Center(child: Text('Enter a name to continue.'))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      elevation: 0,
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.badge_outlined),
                            title: Text('You are $_participantName'),
                            subtitle: const Text('Your name is shown when you add or complete a task.'),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.sync),
                            title: const Text('Project connection'),
                            subtitle: Text(_connectionStatus),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_tasks.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(28),
                        child: Center(child: Text('No tasks in this project yet.')),
                      )
                    else
                      ..._tasks.map((task) {
                        final done = (task['is_done'] as int? ?? 0) == 1;
                        final creator = task['created_by'] as String?;
                        final completer = task['completed_by'] as String?;
                        return Card(
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: 10),
                          child: CheckboxListTile(
                            value: done,
                            onChanged: (value) => _toggleTask(task, value ?? false),
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(
                              task['title'] as String,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                decoration: done ? TextDecoration.lineThrough : null,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 5),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (creator != null && creator.isNotEmpty)
                                    Text('Added by $creator'),
                                  if (done && completer != null && completer.isNotEmpty)
                                    Text('Completed by $completer',
                                      style: TextStyle(
                                        color: Theme.of(context).colorScheme.primary,
                                        fontWeight: FontWeight.w700,
                                      )),
                                ],
                              ),
                            ),
                            secondary: IconButton(
                              tooltip: 'Delete task',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () async {
                                await widget.database.deleteProjectTask(task['id'] as int);
                                await _loadTasks();
                                await _broadcastSnapshot();
                              },
                            ),
                          ),
                        );
                      }),
                  ],
                ),
    );
  }
}
).hasMatch(shareId)) return;
    final projectName = uri.queryParameters['name'] ?? 'Shared project';
    final database = TaskDatabase.instance;
    final relay = uri.queryParameters['relay'];
    if (relay != null) {
      final relayUri = Uri.tryParse(relay);
      if (relayUri != null && relayUri.scheme == 'https' && relayUri.host.isNotEmpty) {
        await database.saveSetting('signaling_url', '${relayUri.scheme}://${relayUri.authority}');
      }
    }
    final projectId = await database.getOrCreateSharedProject(shareId, name: projectName);
    final projects = await database.getSharedProjects();
    final project = projects.firstWhere((item) => item['id'] == projectId);
    planlyNavigatorKey.currentState?.push(MaterialPageRoute(
      builder: (_) => SharedProjectPage(
        database: database,
        projectId: projectId,
        projectName: project['name'] as String,
      ),
    ));
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: PlanlyLocale.current,
      builder: (context, locale, child) => MaterialApp(
        navigatorKey: planlyNavigatorKey,
        locale: locale,
        supportedLocales: PlanlyLocale.supported,
        localizationsDelegates: const [
          PlanlyStringsDelegate(),
          DefaultMaterialLocalizations.delegate,
          DefaultWidgetsLocalizations.delegate,
          DefaultCupertinoLocalizations.delegate,
        ],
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
      ),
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
  List<Map<String, Object?>> _sharedProjects = [];
  int _selectedTab = 0;
  DateTime _visibleMonth = DateUtils.dateOnly(DateTime.now());
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());

  @override
  void initState() {
    super.initState();
    _initializeNotifications();
    _loadTasks();
    _loadSharedProjects();
  }

  Future<void> _initializeNotifications() async {
    try {
      await NotificationService.instance.initialize();
      final tasks = await _database.getTasks();
      for (final task in tasks) {
        if (!task.isDone &&
            task.id != null &&
            task.reminderAt != null &&
            task.reminderAt!.isAfter(DateTime.now())) {
          await NotificationService.instance.scheduleReminder(
            id: task.id!,
            taskTitle: task.title,
            reminderAt: task.reminderAt!,
          );
        }
      }
    } catch (error) {
      // The planner remains usable if notification permission is unavailable.
    }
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
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (title == null || title.isEmpty || !mounted) return;

    final addDueDate = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add a due date?'),
        content: const Text('Would you like to schedule this task in your calendar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Choose date'),
          ),
        ],
      ),
    );

    DateTime? dueAt;
    DateTime? reminderAt;
    if (addDueDate == true && mounted) {
      dueAt = await showDatePicker(
        context: context,
        initialDate: _selectedDate,
        firstDate: DateTime(2020),
        lastDate: DateTime(2100),
      );
      if (dueAt != null && mounted) {
        final wantsReminder = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Set a reminder?'),
            content: const Text('Choose a time to receive a notification on this device.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('No reminder'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Choose time'),
              ),
            ],
          ),
        );
        if (wantsReminder == true && mounted) {
          final reminderTime = await showTimePicker(
            context: context,
            initialTime: const TimeOfDay(hour: 9, minute: 0),
          );
          if (reminderTime != null) {
            reminderAt = DateTime(
              dueAt.year,
              dueAt.month,
              dueAt.day,
              reminderTime.hour,
              reminderTime.minute,
            );
            if (!reminderAt.isAfter(DateTime.now())) {
              reminderAt = null;
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Choose a future reminder time.')),
                );
              }
            }
          }
        }
      }
    }

    final task = await _database.addTask(
      title,
      dueAt: dueAt,
      reminderAt: reminderAt,
    );
    if (task.id != null && task.reminderAt != null) {
      final permissionGranted =
          await NotificationService.instance.requestPermission();
      if (permissionGranted) {
        await NotificationService.instance.scheduleReminder(
          id: task.id!,
          taskTitle: task.title,
          reminderAt: task.reminderAt!,
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Enable notifications in your device settings to receive reminders.'),
          ),
        );
      }
    }
    if (!mounted) return;
    setState(() {
      _tasks.insert(0, task);
      if (dueAt != null) {
        _selectedDate = DateUtils.dateOnly(dueAt);
        _visibleMonth = DateTime(dueAt.year, dueAt.month);
        _selectedTab = 1;
      }
    });
  }

  Future<void> _toggleTask(PlanlyTask task, bool isDone) async {
    final updated = task.copyWith(isDone: isDone);
    await _database.updateTask(updated);
    if (task.id != null) {
      if (isDone) {
        await NotificationService.instance.cancelReminder(task.id!);
      } else if (task.reminderAt != null) {
        await NotificationService.instance.scheduleReminder(
          id: task.id!,
          taskTitle: task.title,
          reminderAt: task.reminderAt!,
        );
      }
    }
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
    await NotificationService.instance.cancelReminder(task.id!);
    if (!mounted) return;
    setState(() => _tasks.removeWhere((item) => item.id == task.id));
  }

  String _dateLabel(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}';
  }

  String _monthLabel(DateTime date) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  Widget _buildTaskCard(PlanlyTask task) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: CheckboxListTile(
        value: task.isDone,
        onChanged: (value) => _toggleTask(task, value ?? false),
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(
          task.title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            decoration: task.isDone ? TextDecoration.lineThrough : null,
            color: task.isDone ? Colors.grey : null,
          ),
        ),
        subtitle: task.dueAt == null
            ? null
            : Text('Due ${_dateLabel(task.dueAt!)}'),
        secondary: IconButton(
          tooltip: 'Delete task',
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _deleteTask(task),
        ),
      ),
    );
  }

  Widget _buildTasksPage() {
    final completed = _tasks.where((task) => task.isDone).length;
    return ListView(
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
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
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
                      'YOUR PROGRESS',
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
                        value: _tasks.isEmpty ? 0 : completed / _tasks.length,
                        minHeight: 7,
                        backgroundColor: Colors.white30,
                        valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 38),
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
            child: Center(child: Text('No tasks yet. Add your first one!')),
          )
        else
          ..._tasks.map(_buildTaskCard),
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
            title: const Text('Shared lists', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Plan with friends, family or your team'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => setState(() => _selectedTab = 2),
          ),
        ),
      ],
    );
  }

  Widget _buildCalendarPage() {
    final firstDay = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final daysInMonth = DateUtils.getDaysInMonth(_visibleMonth.year, _visibleMonth.month);
    final mondayOffset = firstDay.weekday - 1;
    final cellCount = ((mondayOffset + daysInMonth + 6) ~/ 7) * 7;
    final selectedTasks = _tasks.where((task) {
      if (task.dueAt == null) return false;
      return DateUtils.isSameDay(task.dueAt, _selectedDate);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      children: [
        Text(
          'YOUR SCHEDULE',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                letterSpacing: 1.4,
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          'Calendar',
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 20),
        Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () => setState(() {
                        _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month - 1);
                      }),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text(
                      _monthLabel(_visibleMonth),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    IconButton(
                      onPressed: () => setState(() {
                        _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1);
                      }),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    'M', 'T', 'W', 'T', 'F', 'S', 'S'
                  ].map((day) => Expanded(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(day, style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  )).toList(),
                ),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: cellCount,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 5,
                    crossAxisSpacing: 5,
                  ),
                  itemBuilder: (context, index) {
                    final dayNumber = index - mondayOffset + 1;
                    if (dayNumber < 1 || dayNumber > daysInMonth) {
                      return const SizedBox.shrink();
                    }
                    final date = DateTime(_visibleMonth.year, _visibleMonth.month, dayNumber);
                    final isSelected = DateUtils.isSameDay(date, _selectedDate);
                    final isToday = DateUtils.isSameDay(date, DateTime.now());
                    final hasTasks = _tasks.any((task) =>
                      task.dueAt != null && DateUtils.isSameDay(task.dueAt, date));
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => _selectedDate = date),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected ? Theme.of(context).colorScheme.primary : null,
                          borderRadius: BorderRadius.circular(12),
                          border: isToday && !isSelected
                              ? Border.all(color: Theme.of(context).colorScheme.primary)
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$dayNumber',
                              style: TextStyle(
                                fontWeight: isSelected || isToday ? FontWeight.w800 : FontWeight.w500,
                                color: isSelected ? Colors.white : null,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: hasTasks
                                    ? (isSelected ? Colors.white : Theme.of(context).colorScheme.primary)
                                    : Colors.transparent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _dateLabel(_selectedDate) + ' · ' + _monthLabel(_selectedDate),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            TextButton.icon(
              onPressed: _addTask,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add task'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (selectedTasks.isEmpty)
          const Card(
            elevation: 0,
            child: Padding(
              padding: EdgeInsets.all(22),
              child: Center(child: Text('No tasks scheduled for this day.')),
            ),
          )
        else
          ...selectedTasks.map(_buildTaskCard),
      ],
    );
  }

  Future<void> _loadSharedProjects() async {
    try {
      final projects = await _database.getSharedProjects();
      if (!mounted) return;
      setState(() => _sharedProjects = projects);
    } catch (_) {
      // Personal planning remains available if project storage fails.
    }
  }

  Future<void> _createSharedProject() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New shared project'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Project name'),
          textCapitalization: TextCapitalization.sentences,
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty) return;
    await _database.addSharedProject(name);
    await _loadSharedProjects();
  }

  Widget _buildSharedPage() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      children: [
        Text('TOGETHER IS BETTER',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              letterSpacing: 1.4,
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w700,
            )),
        const SizedBox(height: 8),
        Text('Shared projects',
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text('Projects are stored on this device. Online invitations and live syncing are the next development step.'),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _createSharedProject,
          icon: const Icon(Icons.add),
          label: const Text('Create project'),
        ),
        const SizedBox(height: 16),
        if (_sharedProjects.isEmpty)
          const Card(
            elevation: 0,
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(children: [
                Icon(Icons.folder_open_outlined, size: 44),
                SizedBox(height: 12),
                Text('No projects yet', style: TextStyle(fontWeight: FontWeight.w700)),
                SizedBox(height: 6),
                Text('Create your first project. It will be saved locally on this phone.',
                    textAlign: TextAlign.center),
              ]),
            ),
          )
        else
          ..._sharedProjects.map((project) {
            final id = project['id'] as int;
            return Card(
              elevation: 0,
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.folder_outlined)),
                title: Text(project['name'] as String,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Open project · Local storage'),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => SharedProjectPage(
                  database: _database,
                  projectId: id,
                  projectName: project['name'] as String,
                ),
              )),
              trailing: IconButton(
                  tooltip: 'Delete project',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    await _database.deleteSharedProject(id);
                    await _loadSharedProjects();
                  },
                ),
              ),
            );
          }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [_buildTasksPage(), _buildCalendarPage(), _buildSharedPage()];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Planly', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.5)),
        actions: [
          const CircleAvatar(radius: 16, child: Icon(Icons.person_outline, size: 19)),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: _isLoading ? const Center(child: CircularProgressIndicator()) : pages[_selectedTab],
      ),
      floatingActionButton: _selectedTab == 2
          ? null
          : FloatingActionButton(onPressed: _addTask, child: const Icon(Icons.add)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) => setState(() => _selectedTab = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.check_circle_outline), label: 'Tasks'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), label: 'Calendar'),
          NavigationDestination(icon: Icon(Icons.people_outline), label: 'Shared'),
        ],
      ),
    );
  }
}


class SharedProjectPage extends StatefulWidget {
  const SharedProjectPage({
    super.key,
    required this.database,
    required this.projectId,
    required this.projectName,
  });

  final TaskDatabase database;
  final int projectId;
  final String projectName;

  @override
  State<SharedProjectPage> createState() => _SharedProjectPageState();
}

class _SharedProjectPageState extends State<SharedProjectPage> {
  List<Map<String, Object?>> _tasks = [];
  String? _participantName;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    var name = await widget.database.getParticipantName();
    if (name == null || name.trim().isEmpty) {
      name = await _askForName();
      if (name == null || name.trim().isEmpty) {
        if (mounted) setState(() => _loading = false);
        return;
      }
      await widget.database.saveParticipantName(name.trim());
    }
    await _loadTasks();
    if (!mounted) return;
    setState(() {
      _participantName = name!.trim();
      _loading = false;
    });
  }

  Future<String?> _askForName() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Your name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'How should others see you?'),
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _loadTasks() async {
    final tasks = await widget.database.getProjectTasks(widget.projectId);
    if (!mounted) return;
    setState(() => _tasks = tasks);
  }

  Future<void> _addTask() async {
    final name = _participantName;
    if (name == null) return;
    final controller = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add project task'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Task description'),
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Add task'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (title == null || title.isEmpty) return;
    await widget.database.addProjectTask(widget.projectId, title, name);
    await _loadTasks();
  }

  Future<void> _toggleTask(Map<String, Object?> task, bool done) async {
    final name = _participantName;
    if (name == null) return;
    await widget.database.setProjectTaskDone(task['id'] as int, done, name);
    await _loadTasks();
  }

  Future<void> _changeName() async {
    final controller = TextEditingController(text: _participantName ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change your display name'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty) return;
    await widget.database.saveParticipantName(name);
    if (!mounted) return;
    setState(() => _participantName = name);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.projectName),
        actions: [
          IconButton(
            tooltip: 'Change display name',
            onPressed: _changeName,
            icon: const Icon(Icons.person_outline),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _participantName == null ? null : _addTask,
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _participantName == null
              ? const Center(child: Text('Enter a name to continue.'))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      elevation: 0,
                      child: ListTile(
                        leading: const Icon(Icons.badge_outlined),
                        title: Text('You are $_participantName'),
                        subtitle: const Text('Your name is shown when you add or complete a task.'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_tasks.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(28),
                        child: Center(child: Text('No tasks in this project yet.')),
                      )
                    else
                      ..._tasks.map((task) {
                        final done = (task['is_done'] as int? ?? 0) == 1;
                        final creator = task['created_by'] as String?;
                        final completer = task['completed_by'] as String?;
                        return Card(
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: 10),
                          child: CheckboxListTile(
                            value: done,
                            onChanged: (value) => _toggleTask(task, value ?? false),
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(
                              task['title'] as String,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                decoration: done ? TextDecoration.lineThrough : null,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 5),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (creator != null && creator.isNotEmpty)
                                    Text('Added by $creator'),
                                  if (done && completer != null && completer.isNotEmpty)
                                    Text('Completed by $completer',
                                      style: TextStyle(
                                        color: Theme.of(context).colorScheme.primary,
                                        fontWeight: FontWeight.w700,
                                      )),
                                ],
                              ),
                            ),
                            secondary: IconButton(
                              tooltip: 'Delete task',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () async {
                                await widget.database.deleteProjectTask(task['id'] as int);
                                await _loadTasks();
                              },
                            ),
                          ),
                        );
                      }),
                  ],
                ),
    );
  }
}
