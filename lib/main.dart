
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SmartAssistantApp());
}

const Color navy = Color(0xFF101426);
const Color surface = Color(0xFF1B2238);
const Color purple = Color(0xFF9277F5);
const Color mint = Color(0xFF5ED6B0);
const Color gold = Color(0xFFFFC66D);

class Task {
  String id;
  String title;
  String category;
  String priority;
  String dueDate;
  bool done;

  Task({
    required this.id,
    required this.title,
    required this.category,
    required this.priority,
    required this.dueDate,
    this.done = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'category': category,
    'priority': priority,
    'dueDate': dueDate,
    'done': done,
  };

  factory Task.fromJson(Map<String, dynamic> json) => Task(
    id: json['id'] ?? '',
    title: json['title'] ?? '',
    category: json['category'] ?? 'Personal',
    priority: json['priority'] ?? 'Medium',
    dueDate: json['dueDate'] ?? '',
    done: json['done'] ?? false,
  );
}

class Habit {
  String id;
  String title;
  String category;
  int streak;
  String lastCompleted;

  Habit({
    required this.id,
    required this.title,
    required this.category,
    this.streak = 0,
    this.lastCompleted = '',
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'category': category,
    'streak': streak,
    'lastCompleted': lastCompleted,
  };

  factory Habit.fromJson(Map<String, dynamic> json) => Habit(
    id: json['id'] ?? '',
    title: json['title'] ?? '',
    category: json['category'] ?? 'Personal',
    streak: json['streak'] ?? 0,
    lastCompleted: json['lastCompleted'] ?? '',
  );
}

class Goal {
  String id;
  String title;
  String description;
  int progress;

  Goal({
    required this.id,
    required this.title,
    required this.description,
    this.progress = 0,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'progress': progress,
  };

  factory Goal.fromJson(Map<String, dynamic> json) => Goal(
    id: json['id'] ?? '',
    title: json['title'] ?? '',
    description: json['description'] ?? '',
    progress: json['progress'] ?? 0,
  );
}

class SmartAssistantApp extends StatelessWidget {
  const SmartAssistantApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Assistant',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: navy,
        colorScheme: ColorScheme.fromSeed(
          seedColor: purple,
          brightness: Brightness.dark,
          surface: surface,
        ),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: navy,
          elevation: 0,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int selectedTab = 0;
  bool loading = true;

  List<Task> tasks = [];
  List<Habit> habits = [];
  List<Goal> goals = [];

  final assistantController = TextEditingController();
  final List<Map<String, String>> chat = [];

  String get today {
    final d = DateTime.now();
    return '${d.year}-${d.month}-${d.day}';
  }

  @override
  void initState() {
    super.initState();
    loadData();
  }

  @override
  void dispose() {
    assistantController.dispose();
    super.dispose();
  }

  Future<void> loadData() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final savedTasks = prefs.getString('tasks');
      final savedHabits = prefs.getString('habits');
      final savedGoals = prefs.getString('goals');

      if (savedTasks != null) {
        tasks = (jsonDecode(savedTasks) as List)
            .map((e) => Task.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }

      if (savedHabits != null) {
        habits = (jsonDecode(savedHabits) as List)
            .map((e) => Habit.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }

      if (savedGoals != null) {
        goals = (jsonDecode(savedGoals) as List)
            .map((e) => Goal.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (e) {
      debugPrint('Loading error: $e');
    }

    if (mounted) setState(() => loading = false);
  }

  Future<void> saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'tasks',
      jsonEncode(tasks.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      'habits',
      jsonEncode(habits.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      'goals',
      jsonEncode(goals.map((e) => e.toJson()).toList()),
    );
  }

  int get completedTasks => tasks.where((t) => t.done).length;

  int get pendingTasks => tasks.where((t) => !t.done).length;

  int get completedHabits =>
      habits.where((h) => h.lastCompleted == today).length;

  double get completionRate =>
      tasks.isEmpty ? 0 : completedTasks / tasks.length;

  void notify(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> addTask() async {
    final title = TextEditingController();
    final category = TextEditingController(text: 'Personal');
    String priority = 'Medium';
    DateTime? due;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('New task'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Task title',
                    prefixIcon: Icon(Icons.edit_note),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: category,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: priority,
                  decoration: const InputDecoration(
                    labelText: 'Priority',
                  ),
                  items: ['Low', 'Medium', 'High']
                      .map((p) => DropdownMenuItem(
                            value: p,
                            child: Text(p),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) update(() => priority = v);
                  },
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(
                        const Duration(days: 3650),
                      ),
                    );
                    if (picked != null) update(() => due = picked);
                  },
                  icon: const Icon(Icons.calendar_month),
                  label: Text(
                    due == null
                        ? 'Choose due date'
                        : '${due!.day}/${due!.month}/${due!.year}',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                context,
                title.text.trim().isNotEmpty,
              ),
              child: const Text('Save task'),
            ),
          ],
        ),
      ),
    );

    if (result == true && title.text.trim().isNotEmpty) {
      setState(() {
        tasks.add(Task(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          title: title.text.trim(),
          category: category.text.trim().isEmpty
              ? 'Personal'
              : category.text.trim(),
          priority: priority,
          dueDate: due == null
              ? ''
              : '${due!.year}-${due!.month}-${due!.day}',
        ));
      });
      await saveData();
      notify('Task added successfully');
    }

    title.dispose();
    category.dispose();
  }

  Future<void> addHabit() async {
    final title = TextEditingController();
    final category = TextEditingController(text: 'Personal');

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create habit'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: title,
              decoration: const InputDecoration(
                labelText: 'Habit name',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: category,
              decoration: const InputDecoration(
                labelText: 'Category',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              title.text.trim().isNotEmpty,
            ),
            child: const Text('Create'),
          ),
        ],
      ),
    );

    if (result == true && title.text.trim().isNotEmpty) {
      setState(() {
        habits.add(Habit(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          title: title.text.trim(),
          category: category.text.trim(),
        ));
      });
      await saveData();
      notify('Habit created');
    }

    title.dispose();
    category.dispose();
  }

  Future<void> addGoal() async {
    final title = TextEditingController();
    final description = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create goal'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: title,
              decoration: const InputDecoration(
                labelText: 'Goal title',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: description,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              title.text.trim().isNotEmpty,
            ),
            child: const Text('Create goal'),
          ),
        ],
      ),
    );

    if (result == true && title.text.trim().isNotEmpty) {
      setState(() {
        goals.add(Goal(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          title: title.text.trim(),
          description: description.text.trim(),
        ));
      });
      await saveData();
      notify('Goal created');
    }

    title.dispose();
    description.dispose();
  }

  Future<void> updateGoal(Goal goal, int value) async {
    setState(() => goal.progress = value);
    await saveData();
  }

  Future<void> toggleTask(Task task) async {
    setState(() => task.done = !task.done);
    await saveData();
  }

  Future<void> toggleHabit(Habit habit) async {
    setState(() {
      if (habit.lastCompleted == today) {
        habit.lastCompleted = '';
      } else {
        habit.lastCompleted = today;
        habit.streak++;
      }
    });
    await saveData();
  }

  Future<void> deleteTask(Task task) async {
    setState(() => tasks.removeWhere((t) => t.id == task.id));
    await saveData();
  }

  Future<void> deleteHabit(Habit habit) async {
    setState(() => habits.removeWhere((h) => h.id == habit.id));
    await saveData();
  }

  Future<void> deleteGoal(Goal goal) async {
    setState(() => goals.removeWhere((g) => g.id == goal.id));
    await saveData();
  }

  String assistantAnswer(String question) {
    final q = question.toLowerCase();

    if (q.contains('task') || q.contains('مهام')) {
      if (tasks.isEmpty) {
        return 'You have no tasks yet. Add your first task and I can help you organize it.';
      }
      return 'You have ${tasks.length} tasks: $completedTasks completed and $pendingTasks remaining. Start with a high-priority task, then work through the smaller ones.';
    }

    if (q.contains('habit') || q.contains('عادة')) {
      return 'You have ${habits.length} habits. You completed $completedHabits today. Small consistent actions can help you build a sustainable routine.';
    }

    if (q.contains('goal') || q.contains('هدف')) {
      if (goals.isEmpty) return 'Create a goal first. Break it into small milestones to make progress easier to track.';
      final average = goals.fold<int>(
        0,
        (sum, goal) => sum + goal.progress,
      ) ~/ goals.length;
      return 'You have ${goals.length} goals. Your average recorded progress is $average%. Review the next small step for each goal.';
    }

    if (q.contains('progress') || q.contains('تقدم')) {
      return 'Your task completion rate is ${(completionRate * 100).round()}%. You have $pendingTasks pending tasks and $completedHabits habits completed today.';
    }

    if (q.contains('help') || q.contains('مساعدة')) {
      return 'I can summarize your tasks, habits and goals. Try asking about tasks, habits, goals or your progress.';
    }

    return 'I am your local productivity assistant. I can currently analyze your saved tasks, habits and goals. Try asking me about your tasks, habits, goals or progress. Generative AI is not connected yet.';
  }

  void sendMessage() {
    final question = assistantController.text.trim();
    if (question.isEmpty) return;

    setState(() {
      chat.add({'role': 'user', 'text': question});
      chat.add({
        'role': 'assistant',
        'text': assistantAnswer(question),
      });
      assistantController.clear();
    });
  }

  Widget heading(String title, String subtitle, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: purple.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icon, color: purple, size: 26),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    )),
                Text(subtitle,
                    style: const TextStyle(color: Colors.white60)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget panel({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: child,
    );
  }

  Widget statCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 14),
            Text(value,
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                )),
            Text(label,
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 12,
                )),
          ],
        ),
      ),
    );
  }

  Widget dashboard() {
    final rate = (completionRate * 100).round();
    final recent = tasks.take(4).toList();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('SMART ASSISTANT',
                      style: TextStyle(
                        color: purple,
                        letterSpacing: 2,
                        fontWeight: FontWeight.bold,
                      )),
                  SizedBox(height: 6),
                  Text('Your day, your progress.',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      )),
                ],
              ),
            ),
            CircleAvatar(
              radius: 25,
              backgroundColor: purple.withValues(alpha: 0.2),
              child: const Icon(Icons.auto_awesome, color: purple),
            ),
          ],
        ),
        const SizedBox(height: 27),
        Row(
          children: [
            statCard('Total tasks', '${tasks.length}',
                Icons.task_alt, purple),
            const SizedBox(width: 10),
            statCard('Completed', '$completedTasks',
                Icons.check_circle_outline, mint),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            statCard('Habits today', '$completedHabits',
                Icons.repeat, gold),
            const SizedBox(width: 10),
            statCard('Active goals', '${goals.length}',
                Icons.flag_outlined, Colors.lightBlueAccent),
          ],
        ),
        const SizedBox(height: 25),
        panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Task completion',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  )),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        value: completionRate,
                        minHeight: 10,
                        backgroundColor: Colors.white12,
                        color: mint,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text('$rate%',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      )),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                '$completedTasks completed · $pendingTasks remaining',
                style: const TextStyle(color: Colors.white60),
              ),
            ],
          ),
        ),
        const SizedBox(height: 25),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Recent tasks',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                )),
            TextButton(
              onPressed: () => setState(() => selectedTab = 1),
              child: const Text('View all'),
            ),
          ],
        ),
        if (recent.isEmpty)
          panel(
            child: const Text(
              'Your workspace is ready. Add your first task to get started.',
              style: TextStyle(color: Colors.white60),
            ),
          ),
        ...recent.map((task) => taskTile(task)),
        const SizedBox(height: 15),
        FilledButton.icon(
          onPressed: addTask,
          icon: const Icon(Icons.add),
          label: const Text('Create a new task'),
          style: FilledButton.styleFrom(
            backgroundColor: purple,
            padding: const EdgeInsets.all(15),
          ),
        ),
      ],
    );
  }

  Widget taskTile(Task task) {
    final priorityColor = task.priority == 'High'
        ? Colors.redAccent
        : task.priority == 'Low'
            ? mint
            : gold;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: panel(
        child: Row(
          children: [
            Checkbox(
              value: task.done,
              activeColor: mint,
              onChanged: (_) => toggleTask(task),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      decoration: task.done
                          ? TextDecoration.lineThrough
                          : null,
                      color: task.done ? Colors.white38 : Colors.white,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${task.category} · ${task.priority}${task.dueDate.isEmpty ? '' : ' · ${task.dueDate}'}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.white54,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: priorityColor,
                shape: BoxShape.circle,
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'delete') deleteTask(task);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'delete',
                  child: Text('Delete task'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget tasksPage() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        heading('My Tasks', 'Plan it. Do it. Complete it.',
            Icons.checklist_rounded),
        Row(
          children: [
            statCard('Pending', '$pendingTasks',
                Icons.pending_actions, gold),
            const SizedBox(width: 10),
            statCard('Done', '$completedTasks',
                Icons.task_alt, mint),
          ],
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: addTask,
          icon: const Icon(Icons.add),
          label: const Text('Add task'),
          style: FilledButton.styleFrom(
            backgroundColor: purple,
            padding: const EdgeInsets.all(14),
          ),
        ),
        const SizedBox(height: 20),
        if (tasks.isEmpty)
          panel(
            child: const Text('No tasks yet. Add one to get started.'),
          ),
        ...tasks.map((task) => taskTile(task)),
      ],
    );
  }

  Widget habitsPage() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        heading('Habit Tracker', 'Consistency builds progress.',
            Icons.repeat_rounded),
        panel(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Completed today',
                  style: TextStyle(fontSize: 16)),
              Text('${completedHabits}/${habits.length}',
                  style: const TextStyle(
                    color: mint,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  )),
            ],
          ),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: addHabit,
          icon: const Icon(Icons.add),
          label: const Text('Create habit'),
          style: FilledButton.styleFrom(backgroundColor: purple),
        ),
        const SizedBox(height: 18),
        if (habits.isEmpty)
          panel(
            child: const Text(
              'No habits yet. Start with one small habit.',
            ),
          ),
        ...habits.map((habit) {
          final done = habit.lastCompleted == today;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: panel(
              child: Row(
                children: [
                  Icon(
                    done ? Icons.check_circle : Icons.circle_outlined,
                    color: done ? mint : Colors.white54,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(habit.title,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold)),
                        Text(
                          '${habit.category} · ${habit.streak} recorded completions',
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => toggleHabit(habit),
                    icon: Icon(
                      done ? Icons.undo : Icons.check,
                      color: mint,
                    ),
                    tooltip: done ? 'Undo today' : 'Complete today',
                  ),
                  PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'delete') deleteHabit(habit);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete habit'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget goalsPage() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        heading('My Goals', 'Turn your plans into milestones.',
            Icons.flag_rounded),
        FilledButton.icon(
          onPressed: addGoal,
          icon: const Icon(Icons.add),
          label: const Text('Create goal'),
          style: FilledButton.styleFrom(backgroundColor: purple),
        ),
        const SizedBox(height: 20),
        if (goals.isEmpty)
          panel(
            child: const Text(
              'No goals yet. Define something meaningful to work toward.',
            ),
          ),
        ...goals.map((goal) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            goal.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                            ),
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (v) {
                            if (v == 'delete') deleteGoal(goal);
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete goal'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (goal.description.isNotEmpty)
                      Text(goal.description,
                          style: const TextStyle(color: Colors.white60)),
                    const SizedBox(height: 15),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Progress'),
                        Text('${goal.progress}%',
                            style: const TextStyle(
                              color: mint,
                              fontWeight: FontWeight.bold,
                            )),
                      ],
                    ),
                    Slider(
                      value: goal.progress.toDouble(),
                      min: 0,
                      max: 100,
                      divisions: 20,
                      activeColor: mint,
                      onChanged: (v) => updateGoal(goal, v.round()),
                    ),
                  ],
                ),
              ),
            )),
      ],
    );
  }

  Widget assistantPage() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: heading(
            'Smart Assistant',
            'Your personal productivity companion',
            Icons.auto_awesome,
          ),
        ),
        Expanded(
          child: chat.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(30),
                    child: panel(
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_awesome,
                              color: purple, size: 42),
                          SizedBox(height: 15),
                          Text(
                            'How can I help you today?',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Ask about your tasks, habits, goals or progress.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white60),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: chat.length,
                  itemBuilder: (context, index) {
                    final item = chat[index];
                    final user = item['role'] == 'user';
                    return Align(
                      alignment: user
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 310),
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: user ? purple : surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(item['text'] ?? ''),
                      ),
                    );
                  },
                ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: assistantController,
                    onSubmitted: (_) => sendMessage(),
                    decoration: const InputDecoration(
                      hintText: 'Ask your assistant...',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: sendMessage,
                  style: IconButton.styleFrom(
                    backgroundColor: purple,
                  ),
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      dashboard(),
      tasksPage(),
      habitsPage(),
      goalsPage(),
      assistantPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Smart Assistant',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh data',
            onPressed: () async {
              await loadData();
              notify('Data refreshed');
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : IndexedStack(
              index: selectedTab,
              children: pages,
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedTab,
        onDestinationSelected: (index) {
          setState(() => selectedTab = index);
        },
        backgroundColor: surface,
        indicatorColor: purple.withValues(alpha: 0.25),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            selectedIcon: Icon(Icons.checklist),
            label: 'Tasks',
          ),
          NavigationDestination(
            icon: Icon(Icons.repeat_outlined),
            selectedIcon: Icon(Icons.repeat),
            label: 'Habits',
          ),
          NavigationDestination(
            icon: Icon(Icons.flag_outlined),
            selectedIcon: Icon(Icons.flag),
            label: 'Goals',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'Assistant',
          ),
        ],
      ),
    );
  }
}
