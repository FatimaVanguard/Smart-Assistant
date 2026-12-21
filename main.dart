import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SmartAssistantApp());
}

const Color ink = Color(0xFF172235);
const Color background = Color(0xFFF5F7FB);
const Color card = Color(0xFFFFFFFF);
const Color blue = Color(0xFF4778D8);
const Color teal = Color(0xFF269C87);
const Color amber = Color(0xFFE4A746);
const Color muted = Color(0xFF7C8798);

const Map<String, Map<String, String>> translations = {
  'en': {
    'app': 'Smart Assistant', 'home': 'Overview', 'tasks': 'Tasks',
    'habits': 'Habits', 'goals': 'Goals', 'assistant': 'Assistant',
    'welcome': 'Make today count.', 'overviewSub': 'A clear view of what matters today.',
    'totalTasks': 'Total tasks', 'completed': 'Completed', 'pending': 'Pending',
    'habitsToday': 'Habits today', 'activeGoals': 'Active goals',
    'taskProgress': 'Task progress', 'recentTasks': 'Recent tasks',
    'viewAll': 'View all', 'addTask': 'Add task', 'newTask': 'New task',
    'taskTitle': 'Task title', 'category': 'Category', 'priority': 'Priority',
    'low': 'Low', 'medium': 'Medium', 'high': 'High', 'dueDate': 'Due date',
    'chooseDate': 'Choose due date', 'save': 'Save', 'cancel': 'Cancel',
    'taskAdded': 'Task added', 'noTasks': 'No tasks yet. Add one to get started.',
    'delete': 'Delete', 'deleteTask': 'Delete task', 'myTasks': 'My tasks',
    'organizeTasks': 'Keep your next steps clear and manageable.',
    'createHabit': 'Create habit', 'habitName': 'Habit name',
    'habitCreated': 'Habit created', 'noHabits': 'No habits yet. Start with one small habit.',
    'completedToday': 'Completed today', 'undo': 'Undo', 'markDone': 'Mark done',
    'recorded': 'recorded completions', 'deleteHabit': 'Delete habit',
    'myGoals': 'My goals', 'goalsSub': 'Turn your plans into steady progress.',
    'createGoal': 'Create goal', 'goalTitle': 'Goal title',
    'description': 'Description', 'goalCreated': 'Goal created',
    'noGoals': 'No goals yet. Add a goal you want to work toward.',
    'progress': 'Progress', 'deleteGoal': 'Delete goal',
    'assistantSub': 'Your personal productivity companion',
    'askToday': 'What would you like to work on?',
    'assistantHint': 'Ask about tasks, habits, goals or progress...',
    'assistantIntro': 'I can summarize your saved tasks, habits and goals. Try asking about your tasks, habits, goals or progress.',
    'noTasksAnswer': 'You have no tasks yet. Add your first task to get started.',
    'tasksAnswer': 'You have {all} tasks: {done} completed and {pending} remaining. Consider starting with one important task.',
    'habitsAnswer': 'You have {all} habits, and {done} completed today. Small consistent actions build routines.',
    'goalsAnswer': 'You have {all} goals. Your average recorded progress is {progress}%. Choose one small next step.',
    'progressAnswer': 'Your task completion rate is {rate}%. You have {pending} pending tasks and {habits} habits completed today.',
    'helpAnswer': 'I can summarize your tasks, habits, goals and progress. Ask me about any of those.',
    'localAnswer': 'I am your local productivity assistant. I can analyze your saved tasks, habits and goals. Generative AI is not connected yet.',
    'language': 'Language', 'english': 'English', 'arabic': 'العربية',
    'japanese': '日本語', 'today': 'Today', 'emptyRecent': 'Your workspace is ready. Add a task to begin.',
    'subtitleTasks': 'Plan it. Do it. Complete it.', 'subtitleHabits': 'Consistency builds progress.',
    'refresh': 'Refresh', 'dataRefreshed': 'Data refreshed',
  },
  'ar': {
    'app': 'المساعد الذكي', 'home': 'الرئيسية', 'tasks': 'المهام',
    'habits': 'العادات', 'goals': 'الأهداف', 'assistant': 'المساعد',
    'welcome': 'اجعل يومك مليئًا بالإنجاز.', 'overviewSub': 'نظرة واضحة على أهم ما تريد إنجازه اليوم.',
    'totalTasks': 'إجمالي المهام', 'completed': 'مكتملة', 'pending': 'متبقية',
    'habitsToday': 'عادات اليوم', 'activeGoals': 'الأهداف النشطة',
    'taskProgress': 'تقدم المهام', 'recentTasks': 'أحدث المهام',
    'viewAll': 'عرض الكل', 'addTask': 'إضافة مهمة', 'newTask': 'مهمة جديدة',
    'taskTitle': 'اسم المهمة', 'category': 'التصنيف', 'priority': 'الأولوية',
    'low': 'منخفضة', 'medium': 'متوسطة', 'high': 'مرتفعة', 'dueDate': 'موعد التسليم',
    'chooseDate': 'اختيار موعد', 'save': 'حفظ', 'cancel': 'إلغاء',
    'taskAdded': 'تمت إضافة المهمة', 'noTasks': 'لا توجد مهام بعد. أضيفي أول مهمة للبدء.',
    'delete': 'حذف', 'deleteTask': 'حذف المهمة', 'myTasks': 'مهامي',
    'organizeTasks': 'نظّمي خطواتك القادمة واجعليها واضحة.',
    'createHabit': 'إضافة عادة', 'habitName': 'اسم العادة',
    'habitCreated': 'تمت إضافة العادة', 'noHabits': 'لا توجد عادات بعد. ابدئي بعادة صغيرة.',
    'completedToday': 'المكتمل اليوم', 'undo': 'تراجع', 'markDone': 'تم الإنجاز',
    'recorded': 'مرات الإنجاز المسجلة', 'deleteHabit': 'حذف العادة',
    'myGoals': 'أهدافي', 'goalsSub': 'حوّلي خططك إلى تقدم مستمر.',
    'createGoal': 'إضافة هدف', 'goalTitle': 'اسم الهدف',
    'description': 'الوصف', 'goalCreated': 'تمت إضافة الهدف',
    'noGoals': 'لا توجد أهداف بعد. أضيفي هدفًا تريدين العمل عليه.',
    'progress': 'نسبة الإنجاز', 'deleteGoal': 'حذف الهدف',
    'assistantSub': 'رفيقك الشخصي لتنظيم الإنتاجية',
    'askToday': 'ما الذي تريدين العمل عليه؟',
    'assistantHint': 'اسألي عن المهام أو العادات أو الأهداف أو التقدم...',
    'assistantIntro': 'أستطيع تلخيص المهام والعادات والأهداف المحفوظة. جربي سؤالي عن مهامك أو عاداتك أو أهدافك أو تقدمك.',
    'noTasksAnswer': 'ليس لديك مهام بعد. أضيفي أول مهمة للبدء.',
    'tasksAnswer': 'لديك {all} مهام: {done} مكتملة و{pending} متبقية. يمكنك البدء بمهمة مهمة واحدة.',
    'habitsAnswer': 'لديك {all} عادات، أنجزتِ {done} منها اليوم. الاستمرارية تصنع الفرق.',
    'goalsAnswer': 'لديك {all} أهداف. متوسط التقدم المسجل هو {progress}%. اختاري خطوة صغيرة تالية.',
    'progressAnswer': 'نسبة إكمال المهام {rate}%. لديك {pending} مهام متبقية و{habits} عادات مكتملة اليوم.',
    'helpAnswer': 'أستطيع تلخيص مهامك وعاداتك وأهدافك وتقدمك. اسأليني عن أي منها.',
    'localAnswer': 'أنا مساعد إنتاجية محلي. أستطيع تحليل المهام والعادات والأهداف المحفوظة. لم يتم ربط الذكاء الاصطناعي التوليدي بعد.',
    'language': 'اللغة', 'english': 'English', 'arabic': 'العربية',
    'japanese': '日本語', 'today': 'اليوم', 'emptyRecent': 'مساحة عملك جاهزة. أضيفي مهمة للبدء.',
    'subtitleTasks': 'خططي، أنجزي، وتقدمي.', 'subtitleHabits': 'الاستمرارية تصنع التقدم.',
    'refresh': 'تحديث', 'dataRefreshed': 'تم تحديث البيانات',
  },
  'ja': {
    'app': 'スマートアシスタント', 'home': 'ホーム', 'tasks': 'タスク',
    'habits': '習慣', 'goals': '目標', 'assistant': 'アシスタント',
    'welcome': '今日を大切に。', 'overviewSub': '今日やるべきことをひと目で確認。',
    'totalTasks': 'すべてのタスク', 'completed': '完了', 'pending': '未完了',
    'habitsToday': '今日の習慣', 'activeGoals': '進行中の目標',
    'taskProgress': 'タスクの進捗', 'recentTasks': '最近のタスク',
    'viewAll': 'すべて表示', 'addTask': 'タスクを追加', 'newTask': '新しいタスク',
    'taskTitle': 'タスク名', 'category': 'カテゴリー', 'priority': '優先度',
    'low': '低', 'medium': '中', 'high': '高', 'dueDate': '期限',
    'chooseDate': '期限を選択', 'save': '保存', 'cancel': 'キャンセル',
    'taskAdded': 'タスクを追加しました', 'noTasks': 'タスクはまだありません。最初のタスクを追加しましょう。',
    'delete': '削除', 'deleteTask': 'タスクを削除', 'myTasks': '自分のタスク',
    'organizeTasks': '次のステップを整理して、分かりやすく。',
    'createHabit': '習慣を追加', 'habitName': '習慣の名前',
    'habitCreated': '習慣を追加しました', 'noHabits': '習慣はまだありません。小さな習慣から始めましょう。',
    'completedToday': '今日の達成', 'undo': '元に戻す', 'markDone': '完了にする',
    'recorded': '回達成', 'deleteHabit': '習慣を削除',
    'myGoals': '自分の目標', 'goalsSub': '計画を着実な進歩につなげましょう。',
    'createGoal': '目標を追加', 'goalTitle': '目標名',
    'description': '説明', 'goalCreated': '目標を追加しました',
    'noGoals': '目標はまだありません。取り組みたい目標を追加しましょう。',
    'progress': '進捗', 'deleteGoal': '目標を削除',
    'assistantSub': 'あなたの生産性を支えるパートナー',
    'askToday': '今日は何に取り組みますか？',
    'assistantHint': 'タスク、習慣、目標、進捗について質問...',
    'assistantIntro': '保存されたタスク、習慣、目標を要約できます。タスクや習慣、目標、進捗について聞いてください。',
    'noTasksAnswer': 'タスクはまだありません。最初のタスクを追加しましょう。',
    'tasksAnswer': 'タスクは全部で{all}件、{done}件完了、{pending}件未完了です。大切なタスクから始めましょう。',
    'habitsAnswer': '習慣は{all}件あり、今日は{done}件達成しました。小さな継続が習慣を作ります。',
    'goalsAnswer': '目標は{all}件です。平均進捗は{progress}%です。次の小さな一歩を選びましょう。',
    'progressAnswer': 'タスク完了率は{rate}%です。未完了タスクは{pending}件、今日達成した習慣は{habits}件です。',
    'helpAnswer': 'タスク、習慣、目標、進捗を要約できます。何でも聞いてください。',
    'localAnswer': '私はローカルの生産性アシスタントです。保存されたタスク、習慣、目標を分析できます。生成AIはまだ接続されていません。',
    'language': '言語', 'english': 'English', 'arabic': 'العربية',
    'japanese': '日本語', 'today': '今日', 'emptyRecent': '準備ができました。タスクを追加して始めましょう。',
    'subtitleTasks': '計画して、実行して、達成する。', 'subtitleHabits': '継続が成長につながります。',
    'refresh': '更新', 'dataRefreshed': 'データを更新しました',
  },
};

String tr(String lang, String key) =>
    translations[lang]?[key] ?? translations['en']![key] ?? key;

String fill(String template, Map<String, String> values) {
  var result = template;
  values.forEach((key, value) => result = result.replaceAll('{$key}', value));
  return result;
}

class Task {
  String id, title, category, priority, dueDate;
  bool done;
  Task({required this.id, required this.title, required this.category,
    required this.priority, required this.dueDate, this.done = false});
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'category': category,
    'priority': priority, 'dueDate': dueDate, 'done': done};
  factory Task.fromJson(Map<String, dynamic> j) => Task(
    id: j['id'] ?? '', title: j['title'] ?? '', category: j['category'] ?? 'Personal',
    priority: j['priority'] ?? 'Medium', dueDate: j['dueDate'] ?? '', done: j['done'] ?? false);
}

class Habit {
  String id, title, category, lastCompleted;
  int streak;
  Habit({required this.id, required this.title, required this.category,
    this.streak = 0, this.lastCompleted = ''});
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'category': category,
    'streak': streak, 'lastCompleted': lastCompleted};
  factory Habit.fromJson(Map<String, dynamic> j) => Habit(
    id: j['id'] ?? '', title: j['title'] ?? '', category: j['category'] ?? 'Personal',
    streak: j['streak'] ?? 0, lastCompleted: j['lastCompleted'] ?? '');
}

class Goal {
  String id, title, description;
  int progress;
  Goal({required this.id, required this.title, required this.description, this.progress = 0});
  Map<String, dynamic> toJson() => {'id': id, 'title': title,
    'description': description, 'progress': progress};
  factory Goal.fromJson(Map<String, dynamic> j) => Goal(
    id: j['id'] ?? '', title: j['title'] ?? '', description: j['description'] ?? '',
    progress: j['progress'] ?? 0);
}

class SmartAssistantApp extends StatefulWidget {
  const SmartAssistantApp({super.key});

  @override
  State<SmartAssistantApp> createState() => _SmartAssistantAppState();
}

class _SmartAssistantAppState extends State<SmartAssistantApp> {
  String language = 'en';

  @override
  void initState() {
    super.initState();
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() => language = prefs.getString('app_language') ?? 'en');
    }
  }

  Future<void> _setLanguage(String value) async {
    setState(() => language = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_language', value);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Assistant',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: blue,
          brightness: Brightness.light,
        ),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: background,
          foregroundColor: ink,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: background,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide(color: Color(0xFFE7EBF2)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide(color: blue, width: 1.4),
          ),
        ),
      ),
      home: MainScreen(
        language: language,
        onLanguageChanged: _setLanguage,
      ),
    );
  }
}

class MainScreen extends StatefulWidget {
  final String language;
  final ValueChanged<String> onLanguageChanged;

  const MainScreen({
    super.key,
    required this.language,
    required this.onLanguageChanged,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int tab = 0;
  bool loading = true;

  List<Task> tasks = [];
  List<Habit> habits = [];
  List<Goal> goals = [];

  final assistantController = TextEditingController();
  final List<Map<String, String>> chat = [];

  String get lang => widget.language;
  String t(String key) => tr(lang, key);

  String get today {
    final d = DateTime.now();
    return '${d.year}-${d.month}-${d.day}';
  }

  int get completedTasks => tasks.where((e) => e.done).length;
  int get pendingTasks => tasks.where((e) => !e.done).length;

  int get completedHabits =>
      habits.where((e) => e.lastCompleted == today).length;

  double get completionRate =>
      tasks.isEmpty ? 0 : completedTasks / tasks.length;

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
      final p = await SharedPreferences.getInstance();

      final a = p.getString('tasks');
      final b = p.getString('habits');
      final c = p.getString('goals');

      if (a != null) {
        tasks = (jsonDecode(a) as List)
            .map((e) => Task.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }

      if (b != null) {
        habits = (jsonDecode(b) as List)
            .map((e) => Habit.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }

      if (c != null) {
        goals = (jsonDecode(c) as List)
            .map((e) => Goal.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (e) {
      debugPrint('Loading error: $e');
    }

    if (mounted) {
      setState(() => loading = false);
    }
  }

  Future<void> saveData() async {
    final p = await SharedPreferences.getInstance();

    await p.setString(
      'tasks',
      jsonEncode(tasks.map((e) => e.toJson()).toList()),
    );

    await p.setString(
      'habits',
      jsonEncode(habits.map((e) => e.toJson()).toList()),
    );

    await p.setString(
      'goals',
      jsonEncode(goals.map((e) => e.toJson()).toList()),
    );
  }

  void message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value),
        behavior: SnackBarBehavior.floating,
        backgroundColor: ink,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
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
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          title: Text(t('newTask')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: t('taskTitle'),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: category,
                  decoration: InputDecoration(
                    labelText: t('category'),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: priority,
                  decoration: InputDecoration(
                    labelText: t('priority'),
                  ),
                  items: ['Low', 'Medium', 'High']
                      .map(
                        (v) => DropdownMenuItem(
                          value: v,
                          child: Text(t(v.toLowerCase())),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) update(() => priority = v);
                  },
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: DateTime.now(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(
                        const Duration(days: 3650),
                      ),
                    );

                    if (picked != null) {
                      update(() => due = picked);
                    }
                  },
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(
                    due == null
                        ? t('chooseDate')
                        : '${due!.day}/${due!.month}/${due!.year}',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t('cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                ctx,
                title.text.trim().isNotEmpty,
              ),
              child: Text(t('save')),
            ),
          ],
        ),
      ),
    );

    if (result == true && title.text.trim().isNotEmpty) {
      setState(() {
        tasks.add(
          Task(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            title: title.text.trim(),
            category: category.text.trim().isEmpty
                ? 'Personal'
                : category.text.trim(),
            priority: priority,
            dueDate: due == null
                ? ''
                : '${due!.year}-${due!.month}-${due!.day}',
          ),
        );
      });

      await saveData();
      message(t('taskAdded'));
    }

    title.dispose();
    category.dispose();
  }

  Future<void> addHabit() async {
    final title = TextEditingController();
    final category = TextEditingController(text: 'Personal');

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('createHabit')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: title,
              decoration: InputDecoration(
                labelText: t('habitName'),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: category,
              decoration: InputDecoration(
                labelText: t('category'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              ctx,
              title.text.trim().isNotEmpty,
            ),
            child: Text(t('save')),
          ),
        ],
      ),
    );

    if (result == true && title.text.trim().isNotEmpty) {
      setState(() {
        habits.add(
          Habit(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            title: title.text.trim(),
            category: category.text.trim(),
          ),
        );
      });

      await saveData();
      message(t('habitCreated'));
    }

    title.dispose();
    category.dispose();
  }

    Future<void> addGoal() async {
    final title = TextEditingController();
    final description = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('createGoal')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: title,
              decoration: InputDecoration(
                labelText: t('goalTitle'),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: description,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: t('description'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              ctx,
              title.text.trim().isNotEmpty,
            ),
            child: Text(t('save')),
          ),
        ],
      ),
    );

    if (result == true && title.text.trim().isNotEmpty) {
      setState(() {
        goals.add(
          Goal(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            title: title.text.trim(),
            description: description.text.trim(),
          ),
        );
      });

      await saveData();
      message(t('goalCreated'));
    }

    title.dispose();
    description.dispose();
  }

  Future<void> toggleTask(Task task) async {
    setState(() => task.done = !task.done);
    await saveData();
  }

  Future<void> toggleHabit(Habit habit) async {
    setState(() {
      if (habit.lastCompleted == today) {
        habit.lastCompleted = '';
        if (habit.streak > 0) habit.streak--;
      } else {
        habit.lastCompleted = today;
        habit.streak++;
      }
    });

    await saveData();
  }

  Future<void> deleteTask(Task task) async {
    setState(() {
      tasks.removeWhere((e) => e.id == task.id);
    });
    await saveData();
  }

  Future<void> deleteHabit(Habit habit) async {
    setState(() {
      habits.removeWhere((e) => e.id == habit.id);
    });
    await saveData();
  }

  Future<void> deleteGoal(Goal goal) async {
    setState(() {
      goals.removeWhere((e) => e.id == goal.id);
    });
    await saveData();
  }

  Future<void> updateGoal(Goal goal, double value) async {
    setState(() => goal.progress = value.round());
    await saveData();
  }

  String assistantAnswer(String question) {
    final q = question.toLowerCase();

    if (q.contains('task') ||
        q.contains('مهام') ||
        q.contains('タスク')) {
      if (tasks.isEmpty) return t('noTasksAnswer');

      return fill(
        t('tasksAnswer'),
        {
          'all': '${tasks.length}',
          'done': '$completedTasks',
          'pending': '$pendingTasks',
        },
      );
    }

    if (q.contains('habit') ||
        q.contains('عادة') ||
        q.contains('習慣')) {
      return fill(
        t('habitsAnswer'),
        {
          'all': '${habits.length}',
          'done': '$completedHabits',
        },
      );
    }

    if (q.contains('goal') ||
        q.contains('هدف') ||
        q.contains('目標')) {
      if (goals.isEmpty) return t('noGoals');

      final avg = goals.fold<int>(
        0,
        (s, g) => s + g.progress,
      ) ~/ goals.length;

      return fill(
        t('goalsAnswer'),
        {
          'all': '${goals.length}',
          'progress': '$avg',
        },
      );
    }

    if (q.contains('progress') ||
        q.contains('تقدم') ||
        q.contains('進捗')) {
      return fill(
        t('progressAnswer'),
        {
          'rate': '${(completionRate * 100).round()}%',
          'pending': '$pendingTasks',
          'habits': '$completedHabits',
        },
      );
    }

    if (q.contains('help') ||
        q.contains('مساعدة') ||
        q.contains('ヘルプ')) {
      return t('helpAnswer');
    }

    return t('localAnswer');
  }

  void sendMessage() {
    final q = assistantController.text.trim();
    if (q.isEmpty) return;

    setState(() {
      chat.add({
        'role': 'user',
        'text': q,
      });

      chat.add({
        'role': 'assistant',
        'text': assistantAnswer(q),
      });

      assistantController.clear();
    });
  }

  Widget panel(
    Widget child, {
    EdgeInsets padding = const EdgeInsets.all(17),
  }) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE9EDF4),
        ),
        boxShadow: [
          BoxShadow(
            color: ink.withOpacity(.035),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget sectionTitle(
    String title, {
    String? subtitle,
    Widget? action,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (action != null) action,
        ],
      ),
    );
  }

  Widget heading(
    String title,
    String subtitle,
    IconData icon,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: blue.withOpacity(.10),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icon, color: blue, size: 24),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: muted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withOpacity(.11),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: color, size: 19),
            ),
            const SizedBox(height: 13),
            Text(
              value,
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(
                color: muted,
                fontSize: 11,
              ),
            ),
          ],
        ),
        padding: const EdgeInsets.all(14),
      ),
    );
  }

  Widget primaryButton(
    String label,
    VoidCallback action, {
    IconData icon = Icons.add,
  }) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: action,
        icon: Icon(icon, size: 19),
        label: Text(label),
        style: FilledButton.styleFrom(
          backgroundColor: blue,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      ),
    );
  }

    Widget dashboard() {
    final rate = (completionRate * 100).round();
    final recent = tasks.take(4).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t('app').toUpperCase(),
                    style: const TextStyle(
                      color: blue,
                      fontSize: 11,
                      letterSpacing: 1.6,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    t('welcome'),
                    style: const TextStyle(
                      color: ink,
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    t('overviewSub'),
                    style: const TextStyle(color: muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: blue.withOpacity(.10),
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(Icons.auto_awesome, color: blue),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            statCard(
              t('totalTasks'),
              '${tasks.length}',
              Icons.checklist_rounded,
              blue,
            ),
            const SizedBox(width: 10),
            statCard(
              t('completed'),
              '$completedTasks',
              Icons.task_alt,
              teal,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            statCard(
              t('habitsToday'),
              '$completedHabits',
              Icons.repeat_rounded,
              amber,
            ),
            const SizedBox(width: 10),
            statCard(
              t('activeGoals'),
              '${goals.length}',
              Icons.flag_outlined,
              const Color(0xFF8A72C8),
            ),
          ],
        ),
        const SizedBox(height: 20),
        panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      t('taskProgress'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: ink,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  Text(
                    '$rate%',
                    style: const TextStyle(
                      color: blue,
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: completionRate,
                  minHeight: 8,
                  backgroundColor: const Color(0xFFE9EEF7),
                  color: teal,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                '$completedTasks ${t('completed').toLowerCase()} · '
                '$pendingTasks ${t('pending').toLowerCase()}',
                style: const TextStyle(color: muted, fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        sectionTitle(
          t('recentTasks'),
          action: TextButton(
            onPressed: () => setState(() => tab = 1),
            child: Text(t('viewAll')),
          ),
        ),
        if (recent.isEmpty)
          panel(
            Text(
              t('emptyRecent'),
              style: const TextStyle(color: muted),
            ),
          ),
        ...recent.map(taskTile),
        const SizedBox(height: 12),
        primaryButton(t('addTask'), addTask),
      ],
    );
  }

  Widget taskTile(Task task) {
    final priorityColor = task.priority == 'High'
        ? const Color(0xFFD96B6B)
        : task.priority == 'Low'
            ? teal
            : amber;

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: panel(
        Row(
          children: [
            Checkbox(
              value: task.done,
              activeColor: teal,
              onChanged: (_) => toggleTask(task),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: TextStyle(
                      color: task.done ? muted : ink,
                      fontWeight: FontWeight.w600,
                      decoration: task.done
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${task.category} · '
                    '${t(task.priority.toLowerCase())}'
                    '${task.dueDate.isEmpty ? '' : ' · ${task.dueDate}'}',
                    style: const TextStyle(
                      color: muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: priorityColor,
                shape: BoxShape.circle,
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'delete') deleteTask(task);
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'delete',
                  child: Text(t('deleteTask')),
                ),
              ],
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 7,
        ),
      ),
    );
  }

  Widget tasksPage() => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      heading(
        t('myTasks'),
        t('organizeTasks'),
        Icons.checklist_rounded,
      ),
      Row(
        children: [
          statCard(
            t('pending'),
            '$pendingTasks',
            Icons.pending_actions,
            amber,
          ),
          const SizedBox(width: 10),
          statCard(
            t('completed'),
            '$completedTasks',
            Icons.task_alt,
            teal,
          ),
        ],
      ),
      const SizedBox(height: 18),
      primaryButton(t('addTask'), addTask),
      const SizedBox(height: 18),
      if (tasks.isEmpty)
        panel(
          Text(
            t('noTasks'),
            style: const TextStyle(color: muted),
          ),
        ),
      ...tasks.map(taskTile),
    ],
  );

  Widget habitsPage() => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      heading(
        t('habits'),
        t('subtitleHabits'),
        Icons.repeat_rounded,
      ),
      panel(
        Row(
          children: [
            Expanded(
              child: Text(
                t('completedToday'),
                style: const TextStyle(
                  color: ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              '$completedHabits/${habits.length}',
              style: const TextStyle(
                color: teal,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 17),
      primaryButton(t('createHabit'), addHabit),
      const SizedBox(height: 17),
      if (habits.isEmpty)
        panel(
          Text(
            t('noHabits'),
            style: const TextStyle(color: muted),
          ),
        ),
      ...habits.map((habit) {
        final done = habit.lastCompleted == today;

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: panel(
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: (done ? teal : blue).withOpacity(.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    done ? Icons.check_circle : Icons.repeat,
                    color: done ? teal : blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        habit.title,
                        style: const TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${habit.category} · '
                        '${habit.streak} ${t('recorded')}',
                        style: const TextStyle(
                          color: muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => toggleHabit(habit),
                  tooltip: done ? t('undo') : t('markDone'),
                  icon: Icon(
                    done
                        ? Icons.undo_rounded
                        : Icons.check_circle_outline,
                    color: teal,
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (v) {
                    if (v == 'delete') deleteHabit(habit);
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(t('deleteHabit')),
                    ),
                  ],
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 8,
            ),
          ),
        );
      }),
    ],
  );

  Widget goalsPage() => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      heading(
        t('myGoals'),
        t('goalsSub'),
        Icons.flag_rounded,
      ),
      primaryButton(t('createGoal'), addGoal),
      const SizedBox(height: 18),
      if (goals.isEmpty)
        panel(
          Text(
            t('noGoals'),
            style: const TextStyle(color: muted),
          ),
        ),
      ...goals.map(
        (goal) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        goal.title,
                        style: const TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    PopupMenuButton<String>(
                      onSelected: (v) {
                        if (v == 'delete') deleteGoal(goal);
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(t('deleteGoal')),
                        ),
                      ],
                    ),
                  ],
                ),
                if (goal.description.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      goal.description,
                      style: const TextStyle(
                        color: muted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        t('progress'),
                        style: const TextStyle(
                          color: muted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Text(
                      '${goal.progress}%',
                      style: const TextStyle(
                        color: teal,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: goal.progress.toDouble(),
                  min: 0,
                  max: 100,
                  divisions: 20,
                  activeColor: teal,
                  onChanged: (v) => updateGoal(goal, v),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );

  Widget assistantPage() => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        child: heading(
          t('assistant'),
          t('assistantSub'),
          Icons.auto_awesome_rounded,
        ),
      ),
      Expanded(
        child: chat.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: panel(
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: blue.withOpacity(.10),
                            borderRadius: BorderRadius.circular(17),
                          ),
                          child: const Icon(
                            Icons.auto_awesome,
                            color: blue,
                            size: 26,
                          ),
                        ),
                        const SizedBox(height: 15),
                        Text(
                          t('askToday'),
                          style: const TextStyle(
                            color: ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          t('assistantIntro'),
                          style: const TextStyle(
                            color: muted,
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: chat.length,
                itemBuilder: (ctx, i) {
                  final item = chat[i];
                  final user = item['role'] == 'user';

                  return Align(
                    alignment: user
                        ? AlignmentDirectional.centerEnd
                        : AlignmentDirectional.centerStart,
                    child: Container(
                      constraints: const BoxConstraints(
                        maxWidth: 310,
                      ),
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: user ? blue : card,
                        borderRadius: BorderRadius.circular(15),
                        border: user
                            ? null
                            : Border.all(
                                color: const Color(0xFFE8ECF3),
                              ),
                      ),
                      child: Text(
                        item['text'] ?? '',
                        style: TextStyle(
                          color: user ? Colors.white : ink,
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: assistantController,
                  onSubmitted: (_) => sendMessage(),
                  decoration: InputDecoration(
                    hintText: t('assistantHint'),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 13,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: sendMessage,
                style: IconButton.styleFrom(
                  backgroundColor: blue,
                ),
                icon: const Icon(Icons.arrow_upward_rounded),
              ),
            ],
          ),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final pages = [
      dashboard(),
      tasksPage(),
      habitsPage(),
      goalsPage(),
      assistantPage(),
    ];

    final labels = [
      t('home'),
      t('tasks'),
      t('habits'),
      t('goals'),
      t('assistant'),
    ];

    final icons = [
      Icons.grid_view_rounded,
      Icons.checklist_rounded,
      Icons.repeat_rounded,
      Icons.flag_outlined,
      Icons.auto_awesome_outlined,
    ];

    final selectedIcons = [
      Icons.grid_view_rounded,
      Icons.checklist_rounded,
      Icons.repeat_rounded,
      Icons.flag_rounded,
      Icons.auto_awesome_rounded,
    ];

    return Directionality(
      textDirection: lang == 'ar'
          ? TextDirection.rtl
          : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            t('app'),
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          actions: [
            PopupMenuButton<String>(
              tooltip: t('language'),
              icon: const Icon(Icons.language_rounded),
              onSelected: widget.onLanguageChanged,
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'en',
                  child: Row(
                    children: [
                      const Text('🇬🇧'),
                      const SizedBox(width: 9),
                      Text(t('english')),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'ar',
                  child: Row(
                    children: [
                      const Text('🇪🇬'),
                      const SizedBox(width: 9),
                      Text(t('arabic')),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'ja',
                  child: Row(
                    children: [
                      const Text('🇯🇵'),
                      const SizedBox(width: 9),
                      Text(t('japanese')),
                    ],
                  ),
                ),
              ],
            ),
            IconButton(
              tooltip: t('refresh'),
              onPressed: () async {
                await loadData();
                message(t('dataRefreshed'));
              },
              icon: const Icon(Icons.refresh_rounded),
            ),
            const SizedBox(width: 5),
          ],
        ),
        body: loading
            ? const Center(
                child: CircularProgressIndicator(color: blue),
              )
            : IndexedStack(
                index: tab,
                children: pages,
              ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) {
            setState(() => tab = i);
          },
          backgroundColor: Colors.white,
          indicatorColor: blue.withOpacity(.12),
          elevation: 8,
          destinations: List.generate(
            5,
            (i) => NavigationDestination(
              icon: Icon(icons[i]),
              selectedIcon: Icon(
                selectedIcons[i],
                color: blue,
              ),
              label: labels[i],
            ),
          ),
        ),
      ),
    );
  }
}
