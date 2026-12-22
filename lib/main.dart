import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// ============================================================
//  Discipline & Accountability AI - Pro Edition
// ============================================================

class AppColors {
  static const bg = Color(0xFF0B0B14);
  static const surface = Color(0xFF14142A);
  static const card = Color(0xFF1B1B36);
  static const gold = Color(0xFFFFC857);
  static const violet = Color(0xFF8B5CF6);
  static const deepViolet = Color(0xFF4C1D95);
  static const green = Color(0xFF34D399);
  static const red = Color(0xFFF87171);
  static const teal = Color(0xFF2DD4BF);
}

String two(int n) => n.toString().padLeft(2, '0');

int dayDiff(DateTime a, DateTime b) =>
    DateTime.utc(a.year, a.month, a.day).difference(DateTime.utc(b.year, b.month, b.day)).inDays;

String dueLabel(DateTime d) {
  final diff = dayDiff(d, DateTime.now());
  if (diff == 0) return 'النهاردة';
  if (diff == 1) return 'بكرة';
  if (diff == 2) return 'بعد يومين';
  if (diff == -1) return 'امبارح';
  if (diff < 0) return 'متأخرة ${-diff} يوم';
  if (diff < 7) return 'بعد $diff أيام';
  return '${d.day}/${d.month}';
}

String prioName(int p) => p == 2 ? 'عالية' : (p == 1 ? 'متوسطة' : 'منخفضة');
Color prioColor(int p) => p == 2 ? AppColors.red : (p == 1 ? AppColors.gold : AppColors.teal);

const kCats = ['دراسة', 'عبادة', 'صحة', 'عمل', 'شخصي'];

IconData catIcon(String c) {
  switch (c) {
    case 'دراسة':
      return Icons.menu_book_rounded;
    case 'عبادة':
      return Icons.self_improvement_rounded;
    case 'صحة':
      return Icons.favorite_rounded;
    case 'عمل':
      return Icons.work_rounded;
    default:
      return Icons.person_rounded;
  }
}

BoxDecoration cardDeco({List<Color>? gradient, double radius = 22}) => BoxDecoration(
      color: gradient == null ? AppColors.card : null,
      gradient: gradient == null
          ? null
          : LinearGradient(colors: gradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: Colors.white10),
    );

// ======================= Models =======================

class ChatMsg {
  final String sender; // user | ai | err
  final String text;
  ChatMsg(this.sender, this.text);
  Map<String, dynamic> toJson() => {'s': sender, 't': text};
  factory ChatMsg.fromJson(Map<String, dynamic> j) => ChatMsg(j['s'] as String, j['t'] as String);
}

class SubTask {
  String title;
  bool done;
  SubTask(this.title, [this.done = false]);
  Map<String, dynamic> toJson() => {'t': title, 'd': done};
  factory SubTask.fromJson(Map<String, dynamic> j) => SubTask(j['t'] as String, (j['d'] as bool?) ?? false);
}

class Task {
  final String id;
  String title;
  String note;
  String category;
  int priority; // 0 low, 1 mid, 2 high
  DateTime? due;
  bool done;
  bool daily;
  final DateTime created;
  DateTime? doneAt;
  int focusMin;
  List<SubTask> subs;

  Task({
    required this.id,
    required this.title,
    this.note = '',
    this.category = 'شخصي',
    this.priority = 1,
    this.due,
    this.done = false,
    this.daily = false,
    DateTime? created,
    this.doneAt,
    this.focusMin = 0,
    List<SubTask>? subs,
  })  : created = created ?? DateTime.now(),
        subs = subs ?? <SubTask>[];

  int get subsDone => subs.where((e) => e.done).length;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'note': note,
        'cat': category,
        'pri': priority,
        'due': due?.toIso8601String(),
        'done': done,
        'daily': daily,
        'created': created.toIso8601String(),
        'doneAt': doneAt?.toIso8601String(),
        'focus': focusMin,
        'subs': subs.map((e) => e.toJson()).toList(),
      };

  factory Task.fromJson(Map<String, dynamic> j) => Task(
        id: j['id'] as String,
        title: j['title'] as String,
        note: (j['note'] as String?) ?? '',
        category: (j['cat'] as String?) ?? 'شخصي',
        priority: (j['pri'] as int?) ?? 1,
        due: j['due'] == null ? null : DateTime.parse(j['due'] as String),
        done: (j['done'] as bool?) ?? false,
        daily: (j['daily'] as bool?) ?? false,
        created: j['created'] == null ? null : DateTime.parse(j['created'] as String),
        doneAt: j['doneAt'] == null ? null : DateTime.parse(j['doneAt'] as String),
        focusMin: (j['focus'] as int?) ?? 0,
        subs: ((j['subs'] as List?) ?? <dynamic>[])
            .map((e) => SubTask.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

String taskLine(Task t) {
  final due = t.due == null ? '' : '، ${dueLabel(t.due!)}';
  return '- ${t.title} (أولوية ${prioName(t.priority)}$due)';
}

// ======================= AI Service =======================

class AiException implements Exception {
  final String message;
  final bool retryNext;
  AiException(this.message, {this.retryNext = false});
  @override
  String toString() => message;
}

class AiService {
  static const models = ['gemini-flash-latest', 'gemini-2.5-flash', 'gemini-2.0-flash'];

  static Future<String> generate({
    required String apiKey,
    required String system,
    required List<Map<String, dynamic>> contents,
    double temperature = 0.9,
    int maxTokens = 2048,
    bool json = false,
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty) {
      throw AiException('مفيش مفتاح Gemini. ضيفيه من إعدادات المساعد (أيقونة ⚙️).');
    }
    AiException? last;
    for (final model in models) {
      try {
        final res = await http
            .post(
              Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent'),
              headers: {'Content-Type': 'application/json', 'x-goog-api-key': key},
              body: jsonEncode({
                'system_instruction': {
                  'parts': [
                    {'text': system}
                  ]
                },
                'contents': contents,
                'generationConfig': {
                  'temperature': temperature,
                  'maxOutputTokens': maxTokens,
                  if (json) 'responseMimeType': 'application/json',
                },
              }),
            )
            .timeout(const Duration(seconds: 40));

        if (res.statusCode != 200) {
          String msg = '';
          try {
            final e = jsonDecode(utf8.decode(res.bodyBytes));
            msg = (e['error']['message'] ?? '').toString();
          } catch (_) {}
          final code = res.statusCode;
          if (code == 400 && msg.contains('API key')) {
            throw AiException('المفتاح غلط أو منتهي. اعملي مفتاح جديد من Google AI Studio وحطيه في الإعدادات.');
          }
          if (code == 401 || code == 403) {
            throw AiException('المفتاح مش مقبول أو ممنوع. اتأكدي إنه من Google AI Studio وإن الخدمة مفعلة.');
          }
          if (code == 429) {
            throw AiException('وصلتي للحد المجاني حالياً. استني دقيقة وجرّبي تاني.', retryNext: true);
          }
          if (code == 404 || code >= 500) {
            throw AiException('الخدمة مش متاحة دلوقت (خطأ $code). جرّبي بعد شوية.', retryNext: true);
          }
          throw AiException('حصل خطأ من الخدمة ($code). ${msg.isEmpty ? '' : msg}');
        }

        final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final cands = data['candidates'];
        if (cands is! List || cands.isEmpty) {
          throw AiException('الرد اتحجب أو جه فاضي. جرّبي صياغة تانية.');
        }
        final content = cands[0]['content'];
        final parts = content is Map ? content['parts'] : null;
        if (parts is! List) {
          throw AiException('الرد جه فاضي. جرّبي تاني.');
        }
        final text = parts
            .map((p) => (p is Map && p['thought'] != true) ? (p['text'] ?? '').toString() : '')
            .join()
            .trim();
        if (text.isEmpty) throw AiException('الرد جه فاضي. جرّبي تاني.');
        return text;
      } on AiException catch (e) {
        if (e.retryNext) {
          last = e;
          continue;
        }
        rethrow;
      } on TimeoutException {
        last = AiException('الاتصال بطيء ومفيش رد. جرّبي تاني.');
      } catch (_) {
        last = AiException('مفيش اتصال بالإنترنت أو حصلت مشكلة في الشبكة.');
      }
    }
    throw last ?? AiException('تعذّر الاتصال بالمساعد. جرّبي تاني.');
  }

  static Future<List<String>> breakdown(String apiKey, String title, String note) async {
    final out = await generate(
      apiKey: apiKey,
      system: 'أنت مساعد تخطيط. قسّم المهمة إلى خطوات صغيرة عملية وواضحة بالعامية المصرية، '
          'من 3 إلى 7 خطوات، كل خطوة جملة قصيرة. '
          'ارجع JSON فقط على شكل مصفوفة نصوص، مثال: ["خطوة 1","خطوة 2"]',
      contents: [
        {
          'role': 'user',
          'parts': [
            {'text': 'المهمة: $title${note.isEmpty ? '' : '\nتفاصيل: $note'}'}
          ]
        }
      ],
      temperature: 0.4,
      json: true,
    );
    final a = out.indexOf('[');
    final b = out.lastIndexOf(']');
    if (a < 0 || b <= a) throw AiException('مقدرتش أفهم رد المساعد. جرّبي تاني.');
    try {
      final list = jsonDecode(out.substring(a, b + 1)) as List;
      final res = list.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).take(8).toList();
      if (res.isEmpty) throw AiException('مفيش خطوات رجعت. جرّبي تاني.');
      return res;
    } on FormatException {
      throw AiException('مقدرتش أفهم رد المساعد. جرّبي تاني.');
    }
  }
}

// ======================= State =======================

class AppState extends ChangeNotifier {
  static const prayerNames = ['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء'];
  static const prayerIcons = [
    Icons.nights_stay_rounded,
    Icons.wb_sunny_rounded,
    Icons.wb_twilight_rounded,
    Icons.brightness_4_rounded,
    Icons.bedtime_rounded,
  ];

  late SharedPreferences _p;
  List<String> prayerTimes = ['05:00', '12:00', '15:30', '18:00', '19:30'];
  Map<String, List<int>> log = {};
  Map<String, int> taskLog = {};
  Map<String, int> focusLog = {};
  List<Task> tasks = [];
  List<ChatMsg> messages = [];
  String apiKey = '';
  String mood = 'strict';

  static String keyOf(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';
  static DateTime dayBefore(DateTime d) => DateTime(d.year, d.month, d.day - 1);

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    apiKey = _p.getString('api_key') ?? '';
    mood = _p.getString('mood') ?? 'strict';
    final t = _p.getStringList('prayer_times');
    if (t != null && t.length == 5) prayerTimes = t;

    try {
      final l = _p.getString('log');
      if (l != null) {
        final m = jsonDecode(l) as Map<String, dynamic>;
        log = m.map((k, v) => MapEntry(k, List<int>.from(v as List)));
      }
    } catch (_) {}
    try {
      final l = _p.getString('task_log');
      if (l != null) {
        final m = jsonDecode(l) as Map<String, dynamic>;
        taskLog = m.map((k, v) => MapEntry(k, v as int));
      }
    } catch (_) {}
    try {
      final l = _p.getString('focus_log');
      if (l != null) {
        final m = jsonDecode(l) as Map<String, dynamic>;
        focusLog = m.map((k, v) => MapEntry(k, v as int));
      }
    } catch (_) {}
    try {
      final l = _p.getString('tasks_v2');
      if (l != null) {
        tasks = (jsonDecode(l) as List).map((e) => Task.fromJson(e as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    try {
      final l = _p.getString('messages');
      if (l != null) {
        messages = (jsonDecode(l) as List).map((e) => ChatMsg.fromJson(e as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    if (messages.isEmpty) messages.add(ChatMsg('ai', openingLine(mood)));
    _rollover();
  }

  void _rollover() {
    final now = DateTime.now();
    for (final t in tasks) {
      if (t.daily && t.done && t.doneAt != null && dayDiff(now, t.doneAt!) > 0) {
        t.done = false;
        t.doneAt = null;
        t.due = DateTime(now.year, now.month, now.day);
        for (final s in t.subs) {
          s.done = false;
        }
      }
    }
  }

  void _save() {
    _p.setString('api_key', apiKey);
    _p.setString('mood', mood);
    _p.setStringList('prayer_times', prayerTimes);
    _p.setString('log', jsonEncode(log));
    _p.setString('task_log', jsonEncode(taskLog));
    _p.setString('focus_log', jsonEncode(focusLog));
    _p.setString('tasks_v2', jsonEncode(tasks.map((e) => e.toJson()).toList()));
    final tail = messages.length > 80 ? messages.sublist(messages.length - 80) : messages;
    _p.setString('messages', jsonEncode(tail.map((e) => e.toJson()).toList()));
  }

  void _commit() {
    _save();
    notifyListeners();
  }

  // ---------- Prayers ----------
  bool isDone(int i, [DateTime? d]) => (log[keyOf(d ?? DateTime.now())] ?? const <int>[]).contains(i);
  int countFor(DateTime d) => (log[keyOf(d)] ?? const <int>[]).length;
  int get todayCount => countFor(DateTime.now());

  void setPrayer(int i, bool value) {
    final k = keyOf(DateTime.now());
    final set = (log[k] ?? <int>[]).toSet();
    value ? set.add(i) : set.remove(i);
    log[k] = set.toList()..sort();
    _commit();
  }

  void togglePrayer(int i) => setPrayer(i, !isDone(i));

  void setTime(int i, String v) {
    prayerTimes[i] = v;
    _commit();
  }

  int get streak {
    var d = DateTime.now();
    var s = 0;
    if (countFor(d) < 5) d = dayBefore(d);
    while (countFor(d) == 5) {
      s++;
      d = dayBefore(d);
    }
    return s;
  }

  List<DateTime> get lastWeek {
    final now = DateTime.now();
    return List.generate(7, (i) => DateTime(now.year, now.month, now.day - (6 - i)));
  }

  int get weekPrayers => lastWeek.fold(0, (a, d) => a + countFor(d));
  int get weekTasks => lastWeek.fold(0, (a, d) => a + (taskLog[keyOf(d)] ?? 0));
  int get weekFocus => lastWeek.fold(0, (a, d) => a + (focusLog[keyOf(d)] ?? 0));
  int tasksOn(DateTime d) => taskLog[keyOf(d)] ?? 0;
  int focusOn(DateTime d) => focusLog[keyOf(d)] ?? 0;

  // ---------- Tasks ----------
  static int _cmp(Task a, Task b) {
    if (a.done != b.done) return a.done ? 1 : -1;
    if (a.priority != b.priority) return b.priority.compareTo(a.priority);
    if (a.due != null && b.due != null) {
      final c = a.due!.compareTo(b.due!);
      if (c != 0) return c;
    } else if (a.due != null) {
      return -1;
    } else if (b.due != null) {
      return 1;
    }
    return a.created.compareTo(b.created);
  }

  List<Task> _sorted(Iterable<Task> it) => it.toList()..sort(_cmp);

  List<Task> get todayTasks =>
      _sorted(tasks.where((t) => !t.done && (t.due == null || dayDiff(t.due!, DateTime.now()) <= 0)));
  List<Task> get upcomingTasks =>
      _sorted(tasks.where((t) => !t.done && t.due != null && dayDiff(t.due!, DateTime.now()) > 0));
  List<Task> get doneTasks => _sorted(tasks.where((t) => t.done));
  List<Task> get allTasks => _sorted(tasks);

  int get overdueCount => tasks.where((t) => !t.done && t.due != null && dayDiff(t.due!, DateTime.now()) < 0).length;
  int get doneToday => taskLog[keyOf(DateTime.now())] ?? 0;
  int get focusToday => focusLog[keyOf(DateTime.now())] ?? 0;

  double get todayTaskProgress {
    final total = doneToday + todayTasks.length;
    return total == 0 ? 0.0 : doneToday / total;
  }

  void upsertTask(Task t) {
    final i = tasks.indexWhere((e) => e.id == t.id);
    if (i >= 0) {
      tasks[i] = t;
    } else {
      tasks.add(t);
    }
    _commit();
  }

  Task? removeTask(String id) {
    final i = tasks.indexWhere((e) => e.id == id);
    if (i < 0) return null;
    final t = tasks.removeAt(i);
    _commit();
    return t;
  }

  void restoreTask(Task t) {
    tasks.add(t);
    _commit();
  }

  void toggleTask(String id) {
    final i = tasks.indexWhere((e) => e.id == id);
    if (i < 0) return;
    final t = tasks[i];
    if (!t.done) {
      t.done = true;
      t.doneAt = DateTime.now();
      final k = keyOf(t.doneAt!);
      taskLog[k] = (taskLog[k] ?? 0) + 1;
    } else {
      if (t.doneAt != null) {
        final k = keyOf(t.doneAt!);
        taskLog[k] = max(0, (taskLog[k] ?? 0) - 1);
      }
      t.done = false;
      t.doneAt = null;
    }
    _commit();
  }

  void toggleSub(String id, int idx) {
    final i = tasks.indexWhere((e) => e.id == id);
    if (i < 0 || idx >= tasks[i].subs.length) return;
    tasks[i].subs[idx].done = !tasks[i].subs[idx].done;
    _commit();
  }

  void addFocus(int minutes, String? taskId) {
    if (minutes <= 0) return;
    final k = keyOf(DateTime.now());
    focusLog[k] = (focusLog[k] ?? 0) + minutes;
    if (taskId != null) {
      final i = tasks.indexWhere((e) => e.id == taskId);
      if (i >= 0) tasks[i].focusMin += minutes;
    }
    _commit();
  }

  // ---------- Chat ----------
  static String openingLine(String mood) {
    switch (mood) {
      case 'angry':
        return 'ليه ما صليتيش لحد دلوقت؟ فين حلمك والالتزام اللي وعدتي بيه؟ قوليلي السبب الحقيقي.';
      case 'proud':
        return 'عاش جداً! الالتزام هو أول خطوة لتحقيق حلمك الكبير. كملي كده!';
      default:
        return 'أنا متابع معاكي. مفيش وقت للتسويف، حلمك مستني المجهود!';
    }
  }

  void setMood(String m, {bool announce = false}) {
    mood = m;
    if (announce) messages.add(ChatMsg('ai', openingLine(m)));
    _commit();
  }

  void addMessage(ChatMsg m) {
    messages.add(m);
    _commit();
  }

  void clearChat() {
    messages = [ChatMsg('ai', openingLine(mood))];
    _commit();
  }

  void setApiKey(String k) {
    apiKey = k.trim();
    _commit();
  }

  String aiSystemPrompt() {
    final donePr = [for (var i = 0; i < 5; i++) if (isDone(i)) prayerNames[i]];
    final pending = todayTasks.take(8).map(taskLine).join('\n');
    return 'أنت مساعد شخصي حازم ومحفز بشخصية شبه الروايات التفاعلية. بتتكلم بالعامية المصرية المتزنة وبتخاطب مستخدمة أنثى. '
        'مبتقبلش الأعذار الفارغة (كسل، تأجيل، تسويف)، لكن لو فيه تعب حقيقي بتعترف بيه بلطف وبتديها خطوة صغيرة تبدأ بيها. '
        'دايماً فكّرها بحلمها وبأهمية الصلاة والالتزام. ردودك قصيرة (من 2 لـ 4 جمل) ومباشرة، إلا لو طلبت خطة فاكتبها كنقاط مرتبة بالوقت. '
        'لو حسّيت إنها بتعاني من ضيق نفسي حقيقي، خفّف الحزم وكن حنون وشجعها تتكلم مع شخص قريب منها. '
        'حالتك المزاجية الحالية: $mood. '
        'الصلوات اللي صلتها النهاردة: ${donePr.isEmpty ? "لسه ولا واحدة" : donePr.join("، ")} (${donePr.length} من 5). '
        'سلسلة الالتزام: $streak يوم. '
        'مهامها المتبقية النهاردة:\n${pending.isEmpty ? "مفيش مهام" : pending}';
  }
}

// ======================= App & Shell =======================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  await state.load();
  runApp(DisciplineApp(state: state));
}

class DisciplineApp extends StatelessWidget {
  final AppState state;
  const DisciplineApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Discipline & Accountability AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.bg,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.violet,
          secondary: AppColors.gold,
          surface: AppColors.surface,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: AppColors.surface,
          indicatorColor: AppColors.violet.withOpacity(0.35),
        ),
      ),
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      home: Shell(state: state),
    );
  }
}

class Shell extends StatefulWidget {
  final AppState state;
  const Shell({super.key, required this.state});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;

  void _goTab(int i) => setState(() => _index = i);

  void _goChat(String mood) {
    widget.state.setMood(mood, announce: true);
    setState(() => _index = 4);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(state: s, onGoTab: _goTab),
          TasksScreen(state: s),
          PrayerScreen(state: s, onMood: _goChat),
          StatsScreen(state: s),
          ChatScreen(state: s),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _goTab,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.task_alt_outlined), selectedIcon: Icon(Icons.task_alt_rounded), label: 'المهام'),
          NavigationDestination(icon: Icon(Icons.alarm_outlined), selectedIcon: Icon(Icons.alarm_rounded), label: 'الصلوات'),
          NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights_rounded), label: 'تقدمي'),
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline_rounded), selectedIcon: Icon(Icons.chat_bubble_rounded), label: 'المساعد'),
        ],
      ),
    );
  }
}

void openTaskEditor(BuildContext context, AppState s, [Task? t]) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => TaskEditorPage(state: s, task: t)));
}

void openFocus(BuildContext context, AppState s, [Task? t]) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => FocusPage(state: s, task: t)));
}

// ======================= Home =======================

class HomeScreen extends StatefulWidget {
  final AppState state;
  final void Function(int) onGoTab;
  const HomeScreen({super.key, required this.state, required this.onGoTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _quotes = [
    'ادفعي نفسك، لأن مفيش حد هيعملها بدالك.',
    'نفسك في المستقبل هتشكرك على تعب النهاردة.',
    'ما توقفيش لما تتعبي. وقفي لما تخلصي.',
    'الحاجات العظيمة عمرها ما جت من منطقة الراحة.',
    'احلمي بيه. اتمنيه. وبعدين اعمليه.',
    'النجاح مش هييجي لحد عندك، لازم تروحيله.',
    'كل ما تعبتي أكتر، فرحتك بالإنجاز بتكبر.',
  ];

  int _quote = Random().nextInt(_quotes.length);

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'صباح الخير ☀️';
    if (h < 17) return 'نهارك سعيد 🌤️';
    return 'مساء الخير 🌙';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final done = s.todayCount;
        final top = s.todayTasks.take(3).toList();
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_greeting, style: const TextStyle(color: Colors.white60, fontSize: 14)),
                        const SizedBox(height: 4),
                        const Text('يلا نكمّل الالتزام 💪', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  StreakBadge(days: s.streak),
                ],
              ),
              const SizedBox(height: 20),
              _hero(done),
              const SizedBox(height: 18),
              _prayerRow(s),
              const SizedBox(height: 22),
              Row(
                children: [
                  const Expanded(child: Text('تركيز اليوم', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
                  TextButton(onPressed: () => widget.onGoTab(1), child: const Text('عرض الكل')),
                ],
              ),
              _taskProgress(s),
              if (top.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: Text('مفيش مهام متبقية. ضيفي مهمة جديدة 🎯', style: TextStyle(color: Colors.white38))),
                ),
              for (final t in top)
                TaskTile(
                  key: ValueKey('home_${t.id}'),
                  task: t,
                  onTap: () => openTaskEditor(context, s, t),
                  onToggle: () => s.toggleTask(t.id),
                ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _action(Icons.add_rounded, 'مهمة جديدة', AppColors.violet, () => openTaskEditor(context, s)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _action(Icons.timer_rounded, 'جلسة تركيز', AppColors.gold, () => openFocus(context, s)),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _quoteCard(),
            ],
          ),
        );
      },
    );
  }

  Widget _action(IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withOpacity(0.5)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Widget _taskProgress(AppState s) {
    final total = s.doneToday + s.todayTasks.length;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDeco(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('أنجزتي ${s.doneToday} من $total مهمة', style: const TextStyle(fontWeight: FontWeight.w600))),
              Text('${(s.todayTaskProgress * 100).round()}%', style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: s.todayTaskProgress,
              minHeight: 8,
              backgroundColor: Colors.white12,
              color: AppColors.gold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero(int done) {
    final title = done == 0 ? 'ابدأي يومك بأول صلاة' : (done == 5 ? 'يوم مكتمل، ماشاء الله! 🌟' : 'فاضل ${5 - done} صلوات، كمّلي!');
    final sub = done == 5 ? 'حافظي على السلسلة وما تكسريهاش.' : 'كل صلاة في وقتها خطوة ناحية حلمك.';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: cardDeco(gradient: const [AppColors.deepViolet, Color(0xFF1E1B4B)], radius: 28),
      child: Row(
        children: [
          SizedBox(
            width: 108,
            height: 108,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: done / 5),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => CustomPaint(
                painter: RingPainter(v),
                child: Center(child: Text('$done/5', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800))),
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, height: 1.3)),
                const SizedBox(height: 8),
                Text(sub, style: const TextStyle(color: Colors.white70, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _prayerRow(AppState s) {
    return Row(
      children: List.generate(5, (i) {
        final on = s.isDone(i);
        return Expanded(
          child: GestureDetector(
            onTap: () => s.togglePrayer(i),
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: on ? const LinearGradient(colors: [AppColors.green, Color(0xFF059669)]) : null,
                    color: on ? null : AppColors.card,
                    border: Border.all(color: on ? Colors.transparent : Colors.white12),
                  ),
                  child: Icon(on ? Icons.check_rounded : AppState.prayerIcons[i], color: on ? Colors.white : Colors.white54),
                ),
                const SizedBox(height: 6),
                Text(AppState.prayerNames[i], style: TextStyle(fontSize: 12, color: on ? AppColors.green : Colors.white60)),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _quoteCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 18, 12, 8),
      decoration: cardDeco(),
      child: Column(
        children: [
          const Icon(Icons.format_quote_rounded, size: 32, color: AppColors.gold),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 450),
            child: Padding(
              key: ValueKey(_quote),
              padding: const EdgeInsets.only(left: 10, top: 6, bottom: 6),
              child: Text(_quotes[_quote], textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, height: 1.6)),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: IconButton(
              icon: const Icon(Icons.autorenew_rounded, color: AppColors.gold),
              onPressed: () => setState(() => _quote = (_quote + 1) % _quotes.length),
            ),
          ),
        ],
      ),
    );
  }
}

// ======================= Tasks =======================

class TaskTile extends StatelessWidget {
  final Task task;
  final VoidCallback onTap;
  final VoidCallback onToggle;
  const TaskTile({super.key, required this.task, required this.onTap, required this.onToggle});

  Widget _meta(IconData icon, String text, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 3),
        Text(text, style: TextStyle(fontSize: 12, color: color)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = task;
    final overdue = !t.done && t.due != null && dayDiff(t.due!, DateTime.now()) < 0;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white10)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Material(
          color: AppColors.card,
          child: InkWell(
            onTap: onTap,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 5, color: t.done ? Colors.white12 : prioColor(t.priority)),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onToggle,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Center(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: t.done ? AppColors.green : Colors.transparent,
                            border: Border.all(color: t.done ? AppColors.green : Colors.white30, width: 2),
                          ),
                          child: t.done ? const Icon(Icons.check_rounded, size: 16, color: Colors.black) : null,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.title,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                              decoration: t.done ? TextDecoration.lineThrough : null,
                              color: t.done ? Colors.white38 : Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            children: [
                              _meta(catIcon(t.category), t.category, Colors.white54),
                              if (t.due != null)
                                _meta(Icons.event_rounded, dueLabel(t.due!), overdue ? AppColors.red : AppColors.gold),
                              if (t.subs.isNotEmpty)
                                _meta(Icons.checklist_rtl_rounded, '${t.subsDone}/${t.subs.length}', Colors.white54),
                              if (t.daily) _meta(Icons.repeat_rounded, 'يومية', AppColors.teal),
                              if (t.focusMin > 0) _meta(Icons.timer_rounded, '${t.focusMin} د', AppColors.violet),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TasksScreen extends StatefulWidget {
  final AppState state;
  const TasksScreen({super.key, required this.state});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  int _filter = 0;
  String? _cat;
  static const _filters = ['اليوم', 'القادمة', 'المنجزة', 'الكل'];

  List<Task> _list(AppState s) {
    List<Task> base;
    switch (_filter) {
      case 0:
        base = s.todayTasks;
        break;
      case 1:
        base = s.upcomingTasks;
        break;
      case 2:
        base = s.doneTasks;
        break;
      default:
        base = s.allTasks;
    }
    if (_cat == null) return base;
    return base.where((t) => t.category == _cat).toList();
  }

  Widget _stat(String value, String label, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.white60)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final list = _list(s);
        return Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppColors.violet,
            foregroundColor: Colors.white,
            onPressed: () => openTaskEditor(context, s),
            icon: const Icon(Icons.add_rounded),
            label: const Text('مهمة جديدة'),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 90),
              children: [
                Row(
                  children: [
                    const Expanded(child: Text('مهامي', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800))),
                    IconButton(
                      tooltip: 'جلسة تركيز',
                      icon: const Icon(Icons.timer_rounded, color: AppColors.gold),
                      onPressed: () => openFocus(context, s),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: cardDeco(gradient: const [AppColors.deepViolet, Color(0xFF1E1B4B)]),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _stat('${s.doneToday}', 'منجز اليوم', AppColors.green),
                          _stat('${s.todayTasks.length}', 'متبقي', Colors.white),
                          _stat('${s.overdueCount}', 'متأخرة', s.overdueCount > 0 ? AppColors.red : Colors.white54),
                          _stat('${s.focusToday}د', 'تركيز', AppColors.gold),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: s.todayTaskProgress,
                          minHeight: 8,
                          backgroundColor: Colors.white12,
                          color: AppColors.gold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _filters.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) => ChoiceChip(
                      label: Text(_filters[i]),
                      selected: _filter == i,
                      selectedColor: AppColors.violet.withOpacity(0.5),
                      backgroundColor: AppColors.card,
                      onSelected: (_) => setState(() => _filter = i),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: ChoiceChip(
                          label: const Text('كل التصنيفات'),
                          selected: _cat == null,
                          selectedColor: AppColors.gold.withOpacity(0.35),
                          backgroundColor: AppColors.card,
                          onSelected: (_) => setState(() => _cat = null),
                        ),
                      ),
                      for (final c in kCats)
                        Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: ChoiceChip(
                            avatar: Icon(catIcon(c), size: 16),
                            label: Text(c),
                            selected: _cat == c,
                            selectedColor: AppColors.gold.withOpacity(0.35),
                            backgroundColor: AppColors.card,
                            onSelected: (_) => setState(() => _cat = _cat == c ? null : c),
                          ),
                        ),
                    ],
                  ),
                ),
                if (list.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 50),
                    child: Column(
                      children: [
                        Icon(Icons.inbox_rounded, size: 52, color: Colors.white24),
                        SizedBox(height: 10),
                        Text('مفيش مهام هنا', style: TextStyle(color: Colors.white38)),
                      ],
                    ),
                  ),
                for (final t in list)
                  Dismissible(
                    key: ValueKey(t.id),
                    direction: DismissDirection.startToEnd,
                    background: Container(
                      margin: const EdgeInsets.only(top: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      alignment: AlignmentDirectional.centerStart,
                      decoration: BoxDecoration(color: AppColors.red.withOpacity(0.25), borderRadius: BorderRadius.circular(18)),
                      child: const Icon(Icons.delete_outline_rounded, color: AppColors.red),
                    ),
                    onDismissed: (_) {
                      final removed = s.removeTask(t.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text('تم حذف المهمة'),
                          action: removed == null ? null : SnackBarAction(label: 'تراجع', onPressed: () => s.restoreTask(removed)),
                        ),
                      );
                    },
                    child: TaskTile(
                      task: t,
                      onTap: () => openTaskEditor(context, s, t),
                      onToggle: () => s.toggleTask(t.id),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class TaskEditorPage extends StatefulWidget {
  final AppState state;
  final Task? task;
  const TaskEditorPage({super.key, required this.state, this.task});

  @override
  State<TaskEditorPage> createState() => _TaskEditorPageState();
}

class _TaskEditorPageState extends State<TaskEditorPage> {
  late final TextEditingController _title;
  late final TextEditingController _note;
  final TextEditingController _subCtrl = TextEditingController();
  late String _cat;
  late int _prio;
  DateTime? _due;
  late bool _daily;
  late List<SubTask> _subs;
  bool _aiBusy = false;

  @override
  void initState() {
    super.initState();
    final t = widget.task;
    _title = TextEditingController(text: t?.title ?? '');
    _note = TextEditingController(text: t?.note ?? '');
    _cat = t?.category ?? 'شخصي';
    _prio = t?.priority ?? 1;
    _due = t?.due;
    _daily = t?.daily ?? false;
    _subs = t == null ? <SubTask>[] : t.subs.map((e) => SubTask(e.title, e.done)).toList();
  }

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    _subCtrl.dispose();
    super.dispose();
  }

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      _snack('اكتبي عنوان المهمة الأول');
      return;
    }
    if (_subCtrl.text.trim().isNotEmpty) {
      _subs.add(SubTask(_subCtrl.text.trim()));
    }
    final old = widget.task;
    final t = Task(
      id: old?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      note: _note.text.trim(),
      category: _cat,
      priority: _prio,
      due: _due,
      done: old?.done ?? false,
      daily: _daily,
      created: old?.created,
      doneAt: old?.doneAt,
      focusMin: old?.focusMin ?? 0,
      subs: _subs,
    );
    widget.state.upsertTask(t);
    Navigator.pop(context);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _due ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (d != null) setState(() => _due = DateTime(d.year, d.month, d.day));
  }

  Future<void> _aiBreak() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      _snack('اكتبي عنوان المهمة الأول');
      return;
    }
    if (widget.state.apiKey.trim().isEmpty) {
      _snack('ضيفي مفتاح Gemini الأول من إعدادات المساعد');
      return;
    }
    setState(() => _aiBusy = true);
    try {
      final steps = await AiService.breakdown(widget.state.apiKey, title, _note.text.trim());
      if (!mounted) return;
      setState(() => _subs.addAll(steps.map((e) => SubTask(e))));
    } on AiException catch (e) {
      if (mounted) _snack(e.message);
    } catch (_) {
      if (mounted) _snack('حصل خطأ غير متوقع. جرّبي تاني.');
    }
    if (mounted) setState(() => _aiBusy = false);
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('حذف المهمة؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: AppColors.red)),
          ),
        ],
      ),
    );
    if (ok == true) {
      widget.state.removeTask(widget.task!.id);
      if (mounted) Navigator.pop(context);
    }
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white70)),
      );

  InputDecoration _input(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white38),
        filled: true,
        fillColor: AppColors.card,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      );

  @override
  Widget build(BuildContext context) {
    final editing = widget.task != null;
    final today = DateTime.now();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        title: Text(editing ? 'تعديل المهمة' : 'مهمة جديدة'),
        actions: [
          if (editing) IconButton(icon: const Icon(Icons.delete_outline_rounded, color: AppColors.red), onPressed: _delete),
          TextButton(onPressed: _save, child: const Text('حفظ', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          _label('العنوان'),
          TextField(controller: _title, decoration: _input('مثال: مذاكرة الفصل الثالث')),
          _label('ملاحظات'),
          TextField(controller: _note, minLines: 2, maxLines: 5, decoration: _input('تفاصيل إضافية (اختياري)')),
          _label('التصنيف'),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final c in kCats)
                ChoiceChip(
                  avatar: Icon(catIcon(c), size: 16),
                  label: Text(c),
                  selected: _cat == c,
                  selectedColor: AppColors.violet.withOpacity(0.5),
                  backgroundColor: AppColors.card,
                  onSelected: (_) => setState(() => _cat = c),
                ),
            ],
          ),
          _label('الأولوية'),
          Wrap(
            spacing: 8,
            children: [
              for (final p in [2, 1, 0])
                ChoiceChip(
                  label: Text(prioName(p)),
                  selected: _prio == p,
                  selectedColor: prioColor(p).withOpacity(0.4),
                  backgroundColor: AppColors.card,
                  onSelected: (_) => setState(() => _prio = p),
                ),
            ],
          ),
          _label('الموعد'),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              ChoiceChip(
                label: const Text('بدون موعد'),
                selected: _due == null,
                selectedColor: AppColors.violet.withOpacity(0.5),
                backgroundColor: AppColors.card,
                onSelected: (_) => setState(() => _due = null),
              ),
              ChoiceChip(
                label: const Text('النهاردة'),
                selected: _due != null && dayDiff(_due!, today) == 0,
                selectedColor: AppColors.violet.withOpacity(0.5),
                backgroundColor: AppColors.card,
                onSelected: (_) => setState(() => _due = DateTime(today.year, today.month, today.day)),
              ),
              ChoiceChip(
                label: const Text('بكرة'),
                selected: _due != null && dayDiff(_due!, today) == 1,
                selectedColor: AppColors.violet.withOpacity(0.5),
                backgroundColor: AppColors.card,
                onSelected: (_) => setState(() => _due = DateTime(today.year, today.month, today.day + 1)),
              ),
              ActionChip(
                avatar: const Icon(Icons.event_rounded, size: 16),
                label: Text(_due != null && dayDiff(_due!, today) > 1 ? dueLabel(_due!) : 'اختيار تاريخ'),
                backgroundColor: AppColors.card,
                onPressed: _pickDate,
              ),
            ],
          ),
          const SizedBox(height: 10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('مهمة يومية (بتتكرر كل يوم)'),
            value: _daily,
            activeColor: AppColors.teal,
            onChanged: (v) => setState(() => _daily = v),
          ),
          _label('الخطوات'),
          for (var i = 0; i < _subs.length; i++)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              decoration: cardDeco(radius: 14),
              child: Row(
                children: [
                  Checkbox(
                    value: _subs[i].done,
                    activeColor: AppColors.green,
                    onChanged: (v) => setState(() => _subs[i].done = v ?? false),
                  ),
                  Expanded(child: Text(_subs[i].title, style: TextStyle(decoration: _subs[i].done ? TextDecoration.lineThrough : null))),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18, color: Colors.white38),
                    onPressed: () => setState(() => _subs.removeAt(i)),
                  ),
                ],
              ),
            ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _subCtrl,
                  decoration: _input('ضيفي خطوة...'),
                  onSubmitted: (v) {
                    if (v.trim().isEmpty) return;
                    setState(() {
                      _subs.add(SubTask(v.trim()));
                      _subCtrl.clear();
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: () {
                  if (_subCtrl.text.trim().isEmpty) return;
                  setState(() {
                    _subs.add(SubTask(_subCtrl.text.trim()));
                    _subCtrl.clear();
                  });
                },
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _aiBusy ? null : _aiBreak,
            icon: _aiBusy
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.auto_awesome, color: AppColors.gold),
            label: Text(_aiBusy ? 'بفكّر...' : 'قسّمها لخطوات بالذكاء الاصطناعي'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          ),
          if (editing) ...[
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: () => openFocus(context, widget.state, widget.task),
              icon: const Icon(Icons.timer_rounded),
              label: const Text('ابدأ جلسة تركيز على المهمة دي'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48), backgroundColor: AppColors.deepViolet),
            ),
          ],
        ],
      ),
    );
  }
}

// ======================= Focus Timer =======================

class FocusPage extends StatefulWidget {
  final AppState state;
  final Task? task;
  const FocusPage({super.key, required this.state, this.task});

  @override
  State<FocusPage> createState() => _FocusPageState();
}

class _FocusPageState extends State<FocusPage> {
  int _minutes = 25;
  int _remaining = 25 * 60;
  bool _running = false;
  DateTime? _end;
  Timer? _timer;

  void _start() {
    _end = DateTime.now().add(Duration(seconds: _remaining));
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final ms = _end!.difference(DateTime.now()).inMilliseconds;
      if (ms <= 0) {
        _finish();
      } else {
        setState(() => _remaining = (ms / 1000).ceil());
      }
    });
    setState(() => _running = true);
  }

  void _finish() {
    _timer?.cancel();
    widget.state.addFocus(_minutes, widget.task?.id);
    setState(() {
      _running = false;
      _remaining = _minutes * 60;
    });
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('برافو! 🎉', textAlign: TextAlign.center),
        content: Text('خلصتي $_minutes دقيقة تركيز. خدي استراحة قصيرة.', textAlign: TextAlign.center),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('تمام'))],
      ),
    );
  }

  void _stop() {
    _timer?.cancel();
    final elapsed = (_minutes * 60 - _remaining) ~/ 60;
    widget.state.addFocus(elapsed, widget.task?.id);
    setState(() {
      _running = false;
      _remaining = _minutes * 60;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_running) {
      final elapsed = (_minutes * 60 - _remaining) ~/ 60;
      final st = widget.state;
      final id = widget.task?.id;
      Future.microtask(() => st.addFocus(elapsed, id));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = 1 - _remaining / (_minutes * 60);
    final mm = two(_remaining ~/ 60);
    final ss = two(_remaining % 60);
    return Scaffold(
      appBar: AppBar(backgroundColor: AppColors.bg, title: const Text('جلسة تركيز')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              if (widget.task != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: cardDeco(radius: 16),
                  child: Text('المهمة: ${widget.task!.title}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              const Spacer(),
              SizedBox(
                width: 250,
                height: 250,
                child: CustomPaint(
                  painter: RingPainter(progress.clamp(0.0, 1.0)),
                  child: Center(child: Text('$mm:$ss', style: const TextStyle(fontSize: 52, fontWeight: FontWeight.w800))),
                ),
              ),
              const SizedBox(height: 26),
              Wrap(
                spacing: 8,
                children: [
                  for (final m in [15, 25, 45, 60])
                    ChoiceChip(
                      label: Text('$m د'),
                      selected: _minutes == m,
                      selectedColor: AppColors.violet.withOpacity(0.5),
                      backgroundColor: AppColors.card,
                      onSelected: _running
                          ? null
                          : (_) => setState(() {
                                _minutes = m;
                                _remaining = m * 60;
                              }),
                    ),
                ],
              ),
              const Spacer(),
              _running
                  ? FilledButton.icon(
                      onPressed: _stop,
                      icon: const Icon(Icons.stop_rounded),
                      label: const Text('إيقاف وحفظ اللي خلص'),
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54), backgroundColor: const Color(0xFFDC2626)),
                    )
                  : FilledButton.icon(
                      onPressed: _start,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('ابدأ'),
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54), backgroundColor: AppColors.violet),
                    ),
              const SizedBox(height: 8),
              const Text('سيبي الشاشة مفتوحة أثناء الجلسة.', style: TextStyle(color: Colors.white38, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================= Shared widgets =======================

class RingPainter extends CustomPainter {
  final double progress;
  RingPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = min(size.width, size.height) / 2 - 8;
    final rect = Rect.fromCircle(center: center, radius: r);
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = Colors.white12
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10,
    );
    canvas.drawArc(
      rect,
      -pi / 2,
      2 * pi * progress,
      false,
      Paint()
        ..shader = const SweepGradient(
          colors: [AppColors.violet, AppColors.gold],
          transform: GradientRotation(-pi / 2),
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(RingPainter old) => old.progress != progress;
}

class StreakBadge extends StatelessWidget {
  final int days;
  const StreakBadge({super.key, required this.days});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFFFF8A00), Color(0xFFE52E71)]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🔥', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 6),
          Text('$days', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        ],
      ),
    );
  }
}

class WeekBars extends StatelessWidget {
  final List<DateTime> days;
  final List<int> values;
  final int maxValue;
  final List<Color> colors;
  const WeekBars({super.key, required this.days, required this.values, required this.maxValue, required this.colors});

  static const _names = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];

  @override
  Widget build(BuildContext context) {
    final mx = max(1, maxValue);
    final now = DateTime.now();
    return SizedBox(
      height: 180,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < days.length; i++)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text('${values[i]}', style: const TextStyle(fontSize: 12, color: Colors.white60)),
                  const SizedBox(height: 4),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: min(1.0, values[i] / mx)),
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => Container(
                      width: 22,
                      height: max(6.0, 110 * v),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: colors),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _names[days[i].weekday - 1],
                    style: TextStyle(
                      fontSize: 9.5,
                      color: dayDiff(days[i], now) == 0 ? AppColors.gold : Colors.white54,
                      fontWeight: dayDiff(days[i], now) == 0 ? FontWeight.w800 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

Future<void> askPrayerDialog(BuildContext context, AppState s, int i, void Function(String mood) onMood) {
  final name = AppState.prayerNames[i];
  return showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      icon: Icon(AppState.prayerIcons[i], color: AppColors.gold, size: 38),
      title: Text('تنبيه صلاة $name', textAlign: TextAlign.center),
      content: Text('صليتي $name ولا لسه؟', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 16)),
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowButtonSpacing: 8,
      actions: [
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF059669)),
          onPressed: () {
            s.setPrayer(i, true);
            Navigator.pop(ctx);
            onMood('proud');
          },
          icon: const Icon(Icons.check_circle_rounded),
          label: const Text('صليت'),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
          onPressed: () {
            Navigator.pop(ctx);
            onMood('angry');
          },
          icon: const Icon(Icons.cancel_rounded),
          label: const Text('ما صليتش'),
        ),
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('لاحقاً', style: TextStyle(color: Colors.white54))),
      ],
    ),
  );
}

// ======================= Prayers =======================

class PrayerScreen extends StatelessWidget {
  final AppState state;
  final void Function(String mood) onMood;
  const PrayerScreen({super.key, required this.state, required this.onMood});

  int? _nextIndex() {
    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute;
    for (var i = 0; i < 5; i++) {
      final p = state.prayerTimes[i].split(':');
      if (int.parse(p[0]) * 60 + int.parse(p[1]) > nowMin) return i;
    }
    return null;
  }

  String _remaining(int i) {
    final now = DateTime.now();
    final p = state.prayerTimes[i].split(':');
    final diff = int.parse(p[0]) * 60 + int.parse(p[1]) - (now.hour * 60 + now.minute);
    final h = diff ~/ 60;
    final m = diff % 60;
    if (h == 0) return 'بعد $m دقيقة';
    return 'بعد $h ساعة و$m دقيقة';
  }

  Future<void> _pickTime(BuildContext context, int i) async {
    final p = state.prayerTimes[i].split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1])),
    );
    if (t != null) state.setTime(i, '${two(t.hour)}:${two(t.minute)}');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final next = _nextIndex();
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              const Text('جدول الصلوات', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text('المواعيد تقريبية، اضغطي على الوقت لتعديله حسب مدينتك.', style: TextStyle(color: Colors.white54)),
              const SizedBox(height: 18),
              if (next != null)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: cardDeco(gradient: const [AppColors.deepViolet, Color(0xFF312E81)]),
                  child: Row(
                    children: [
                      Icon(AppState.prayerIcons[next], size: 34, color: AppColors.gold),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('الصلاة القادمة', style: TextStyle(color: Colors.white70, fontSize: 12)),
                            Text('${AppState.prayerNames[next]}  •  ${_remaining(next)}',
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              for (var i = 0; i < 5; i++) _tile(context, i, next == i),
            ],
          ),
        );
      },
    );
  }

  Widget _tile(BuildContext context, int i, bool isNext) {
    final on = state.isDone(i);
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: isNext ? AppColors.gold : Colors.white10, width: isNext ? 1.5 : 1),
      ),
      child: Row(
        children: [
          Icon(AppState.prayerIcons[i], color: on ? AppColors.green : Colors.white54),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppState.prayerNames[i], style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                GestureDetector(
                  onTap: () => _pickTime(context, i),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(state.prayerTimes[i], style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 4),
                      const Icon(Icons.edit_rounded, size: 13, color: Colors.white38),
                    ],
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'تجربة التنبيه',
            icon: const Icon(Icons.notifications_active_outlined, color: Colors.white54),
            onPressed: () => askPrayerDialog(context, state, i, onMood),
          ),
          Switch(value: on, activeColor: AppColors.green, onChanged: (_) => state.togglePrayer(i)),
        ],
      ),
    );
  }
}

// ======================= Stats =======================

class StatsScreen extends StatelessWidget {
  final AppState state;
  const StatsScreen({super.key, required this.state});

  Widget _stat(String emoji, String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: cardDeco(),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 6),
            Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Colors.white54)),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, Widget child) {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
      decoration: cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }

  String _insight() {
    final total = state.weekPrayers;
    if (total >= 30) return '🏆 أسبوع ممتاز في الصلوات! حافظي على نفس الإيقاع.';
    if (total >= 20) return '👏 أداء كويس، بس لسه فيه فجوات. اختاري الصلاة اللي بتفوتك أكتر وركزي عليها.';
    if (total >= 10) return '⚠️ الالتزام متذبذب. حطي تنبيه قبل كل صلاة وابدأي بصلاة ثابتة كل يوم.';
    return '🚨 الأسبوع ده كان ضعيف. مفيش مشكلة، ابدأي النهاردة بصلاة واحدة والباقي هييجي.';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final week = state.lastWeek;
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              const Text('تقدمي', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
              const SizedBox(height: 18),
              Row(
                children: [
                  _stat('🔥', '${state.streak}', 'أيام متتالية'),
                  const SizedBox(width: 10),
                  _stat('✅', '${state.weekTasks}', 'مهام الأسبوع'),
                  const SizedBox(width: 10),
                  _stat('⏱️', '${state.weekFocus}د', 'تركيز الأسبوع'),
                ],
              ),
              _section(
                'الصلوات (آخر 7 أيام)',
                WeekBars(
                  days: week,
                  values: week.map(state.countFor).toList(),
                  maxValue: 5,
                  colors: const [AppColors.deepViolet, AppColors.green],
                ),
              ),
              _section(
                'المهام المنجزة',
                WeekBars(
                  days: week,
                  values: week.map(state.tasksOn).toList(),
                  maxValue: week.map(state.tasksOn).fold(0, max),
                  colors: const [AppColors.deepViolet, AppColors.gold],
                ),
              ),
              _section(
                'دقايق التركيز',
                WeekBars(
                  days: week,
                  values: week.map(state.focusOn).toList(),
                  maxValue: week.map(state.focusOn).fold(0, max),
                  colors: const [AppColors.deepViolet, AppColors.violet],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: cardDeco(gradient: const [Color(0xFF1E1B4B), AppColors.card]),
                child: Text(_insight(), style: const TextStyle(fontSize: 15, height: 1.6, color: Colors.white70)),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ======================= Chat =======================

class ChatScreen extends StatefulWidget {
  final AppState state;
  const ChatScreen({super.key, required this.state});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  bool _loading = false;

  static const _quick = [
    ['خطة يومي', 'اعملي لي خطة ليومي حسب مهامي وصلواتي'],
    ['حفّزني', 'محتاجة تحفيز دلوقت'],
    ['تعبانة', 'أنا تعبانة النهاردة'],
    ['مش قادرة أبدأ', 'مش قادرة أبدأ'],
  ];

  AppState get s => widget.state;

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent + 100,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  List<Map<String, dynamic>> _history() {
    final src = s.messages.where((m) => m.sender == 'user' || m.sender == 'ai').toList();
    final tail = src.length > 14 ? src.sublist(src.length - 14) : src;
    final out = <Map<String, dynamic>>[];
    for (final m in tail) {
      final role = m.sender == 'user' ? 'user' : 'model';
      if (out.isNotEmpty && out.last['role'] == role) {
        final parts = out.last['parts'] as List<dynamic>;
        final first = parts.first as Map<String, dynamic>;
        first['text'] = '${first['text']}\n${m.text}';
      } else {
        out.add(<String, dynamic>{
          'role': role,
          'parts': <dynamic>[
            <String, dynamic>{'text': m.text}
          ],
        });
      }
    }
    while (out.isNotEmpty && out.first['role'] != 'user') {
      out.removeAt(0);
    }
    return out;
  }

  String _offline(String text) {
    if (text.contains('تعب') || text.contains('مذاكر')) {
      return 'مقدّر إنك تعبانة، بس الصلاة هي اللي بتديكي البركة. قومي صلي الأول وبعدين ابدأي بخطوة صغيرة. (فعّلي الذكاء الاصطناعي من ⚙️ عشان أكلمك بجد)';
    }
    if (text.contains('حفز') || text.contains('تحفيز')) {
      return 'فاكرة ليه بدأتي؟ حلمك أكبر من لحظة الكسل دي. قومي دلوقت، خطوة واحدة بس.';
    }
    return 'الأعذار مش هتحقق الحلم. اتوضي وصلي وابدأي بأصغر مهمة قدامك. (فعّلي الذكاء الاصطناعي من ⚙️)';
  }

  Future<void> _send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _loading) return;
    s.addMessage(ChatMsg('user', text));
    _ctrl.clear();
    setState(() => _loading = true);
    _scrollDown();
    try {
      if (s.apiKey.trim().isEmpty) {
        s.addMessage(ChatMsg('ai', _offline(text)));
      } else {
        final reply = await AiService.generate(
          apiKey: s.apiKey,
          system: s.aiSystemPrompt(),
          contents: _history(),
        );
        s.addMessage(ChatMsg('ai', reply));
      }
    } on AiException catch (e) {
      s.addMessage(ChatMsg('err', e.message));
    } catch (_) {
      s.addMessage(ChatMsg('err', 'حصل خطأ غير متوقع. جرّبي تاني.'));
    }
    if (mounted) setState(() => _loading = false);
    _scrollDown();
  }

  String get _moodLabel => s.mood == 'angry' ? 'غاضب وحازم' : (s.mood == 'proud' ? 'فخور بيكي' : 'متابع وحازم');
  IconData get _moodIcon =>
      s.mood == 'angry' ? Icons.local_fire_department_rounded : (s.mood == 'proud' ? Icons.emoji_events_rounded : Icons.psychology_rounded);
  List<Color> get _moodColors => s.mood == 'angry'
      ? const [Color(0xFFEF4444), Color(0xFF991B1B)]
      : (s.mood == 'proud' ? const [AppColors.green, Color(0xFF047857)] : const [AppColors.violet, Color(0xFF5B21B6)]);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final msgs = s.messages;
        return SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 500),
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: _moodColors, begin: Alignment.topLeft, end: Alignment.bottomRight),
                        boxShadow: [BoxShadow(color: _moodColors.first.withOpacity(0.5), blurRadius: 16)],
                      ),
                      child: Icon(_moodIcon, size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('المساعد الحازم', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          Text('الحالة: $_moodLabel', style: const TextStyle(color: Colors.white60, fontSize: 12)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.tune_rounded),
                      onPressed: () => showDialog(context: context, builder: (_) => SettingsDialog(state: s)),
                    ),
                  ],
                ),
              ),
              if (s.apiKey.trim().isEmpty)
                GestureDetector(
                  onTap: () => showDialog(context: context, builder: (_) => SettingsDialog(state: s)),
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: AppColors.gold.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
                    child: const Text(
                      'الذكاء الاصطناعي مش مفعّل. اضغطي هنا وضيفي مفتاح Gemini.',
                      style: TextStyle(color: AppColors.gold, fontSize: 12),
                    ),
                  ),
                ),
              const Divider(height: 1, color: Colors.white10),
              Expanded(
                child: ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(16),
                  itemCount: msgs.length + (_loading ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i == msgs.length) return const Bubble(kind: 'ai', child: TypingDots());
                    final m = msgs[i];
                    return Bubble(
                      kind: m.sender,
                      child: Text(m.text, style: const TextStyle(fontSize: 15, height: 1.5)),
                    );
                  },
                ),
              ),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _quick.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => ActionChip(
                    label: Text(_quick[i][0]),
                    backgroundColor: AppColors.card,
                    onPressed: () => _send(_quick[i][1]),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _ctrl,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: _send,
                        decoration: InputDecoration(
                          hintText: 'اكتبي السبب أو اسألي...',
                          hintStyle: const TextStyle(color: Colors.white38),
                          filled: true,
                          fillColor: AppColors.card,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(26), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => _send(_ctrl.text),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(colors: [AppColors.violet, Color(0xFF6D28D9)]),
                        ),
                        child: const Icon(Icons.send_rounded, size: 22),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class Bubble extends StatelessWidget {
  final String kind; // user | ai | err
  final Widget child;
  const Bubble({super.key, required this.kind, required this.child});

  @override
  Widget build(BuildContext context) {
    final isUser = kind == 'user';
    final isErr = kind == 'err';
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
      builder: (_, v, c) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 14 * (1 - v)), child: c)),
      child: Align(
        alignment: isUser ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
        child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
          margin: const EdgeInsets.symmetric(vertical: 5),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: isUser ? const LinearGradient(colors: [AppColors.violet, Color(0xFF6D28D9)]) : null,
            color: isUser ? null : (isErr ? AppColors.red.withOpacity(0.15) : AppColors.card),
            border: isUser ? null : Border.all(color: isErr ? AppColors.red.withOpacity(0.5) : Colors.white10),
            borderRadius: BorderRadiusDirectional.only(
              topStart: const Radius.circular(20),
              topEnd: const Radius.circular(20),
              bottomStart: Radius.circular(isUser ? 4 : 20),
              bottomEnd: Radius.circular(isUser ? 20 : 4),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class TypingDots extends StatefulWidget {
  const TypingDots({super.key});

  @override
  State<TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<TypingDots> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (i) {
          final t = (sin(2 * pi * (_c.value - i * 0.18)) + 1) / 2;
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
            width: 8,
            height: 8,
            decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.gold.withOpacity(0.3 + 0.7 * t)),
          );
        }),
      ),
    );
  }
}

// ======================= Settings =======================

class SettingsDialog extends StatefulWidget {
  final AppState state;
  const SettingsDialog({super.key, required this.state});

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  late final TextEditingController _key = TextEditingController(text: widget.state.apiKey);
  bool _testing = false;
  String? _result;
  bool _ok = false;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _result = null;
    });
    try {
      final r = await AiService.generate(
        apiKey: _key.text,
        system: 'رد بجملة قصيرة جداً بالعامية المصرية.',
        contents: [
          {
            'role': 'user',
            'parts': [
              {'text': 'قول مرحبا'}
            ]
          }
        ],
        maxTokens: 512,
      );
      _ok = true;
      _result = 'شغّال ✅  الرد: $r';
    } on AiException catch (e) {
      _ok = false;
      _result = e.message;
    } catch (_) {
      _ok = false;
      _result = 'حصل خطأ غير متوقع.';
    }
    if (mounted) setState(() => _testing = false);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text('إعدادات المساعد'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('مفتاح Gemini API', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 8),
            TextField(
              controller: _key,
              obscureText: true,
              decoration: InputDecoration(
                hintText: 'الصقي المفتاح هنا',
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'من Google AI Studio (aistudio.google.com). المفتاح بيتحفظ على جهازك بس.',
              style: TextStyle(color: Colors.white38, fontSize: 12),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _testing ? null : _test,
              icon: _testing
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.wifi_tethering_rounded),
              label: Text(_testing ? 'بجرّب...' : 'اختبار الاتصال'),
            ),
            if (_result != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(_result!, style: TextStyle(color: _ok ? AppColors.green : AppColors.red, fontSize: 13, height: 1.4)),
              ),
          ],
        ),
      ),
      actionsOverflowButtonSpacing: 4,
      actions: [
        TextButton(
          onPressed: () {
            widget.state.clearChat();
            Navigator.pop(context);
          },
          child: const Text('مسح المحادثة', style: TextStyle(color: AppColors.red)),
        ),
        FilledButton(
          onPressed: () {
            widget.state.setApiKey(_key.text);
            Navigator.pop(context);
          },
          child: const Text('حفظ'),
        ),
      ],
    );
  }
}
