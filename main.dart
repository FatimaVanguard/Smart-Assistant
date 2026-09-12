import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const DisciplineApp());
}

class DisciplineApp extends StatelessWidget {
  const DisciplineApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Discipline & Accountability AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F0F1A),
        primaryColor: Colors.deepPurple,
        colorScheme: const ColorScheme.dark(
          primary: Colors.deepPurpleAccent,
          secondary: Colors.amberAccent,
        ),
      ),
      home: const MainNavigationScreen(),
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  String _currentMood = 'strict';

  void _navigateToChatWithMood(String mood) {
    setState(() {
      _currentMood = mood;
      _currentIndex = 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      const MotivationScreen(),
      ScheduleScreen(onTriggerChatWithMood: _navigateToChatWithMood),
      NovelChatScreen(initialMood: _currentMood),
    ];

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        backgroundColor: const Color(0xFF181828),
        selectedItemColor: Colors.amberAccent,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.auto_awesome), label: 'التحفيز'),
          BottomNavigationBarItem(icon: Icon(Icons.alarm), label: 'التذكير'),
          BottomNavigationBarItem(icon: Icon(Icons.chat_bubble_rounded), label: 'المساعد'),
        ],
      ),
    );
  }
}

// ================= 1. الواجهة الأولى: التحفيز =================
class MotivationScreen extends StatefulWidget {
  const MotivationScreen({super.key});

  @override
  State<MotivationScreen> createState() => _MotivationScreenState();
}

class _MotivationScreenState extends State<MotivationScreen> {
  final List<String> _quotes = [
    "Push yourself, because no one else is going to do it for you.",
    "Your future self will thank you for the hard work you put in today.",
    "Don't stop when you're tired. Stop when you're done.",
    "Great things never come from comfort zones.",
    "Dream it. Wish it. Do it.",
    "Success doesn't just find you. You have to go out and get it.",
    "The harder you work for something, the greater you'll feel when you achieve it."
  ];

  late String _currentQuote;

  @override
  void initState() {
    super.initState();
    _getRandomQuote();
  }

  void _getRandomQuote() {
    setState(() {
      _currentQuote = _quotes[Random().nextInt(_quotes.length)];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "WELCOME BACK",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.amberAccent, letterSpacing: 2),
              ),
              const SizedBox(height: 40),
              Card(
                color: const Color(0xFF1A1A2E),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                elevation: 8,
                child: Padding(
                  padding: const EdgeInsets.all(30.0),
                  child: Column(
                    children: [
                      const Icon(Icons.format_quote, size: 40, color: Colors.amberAccent),
                      const SizedBox(height: 15),
                      Text(
                        _currentQuote,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 20, height: 1.5, color: Colors.white),
                      ),
                      const SizedBox(height: 20),
                      IconButton(
                        icon: const Icon(Icons.refresh, color: Colors.amberAccent, size: 30),
                        onPressed: _getRandomQuote,
                      )
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ================= 2. الواجهة الثانية: التذكير =================
class ScheduleScreen extends StatelessWidget {
  final Function(String) onTriggerChatWithMood;
  const ScheduleScreen({super.key, required this.onTriggerChatWithMood});

  void _showOverlayPopup(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E30),
        title: const Text("تنبيه متابعة الصلاة", textAlign: TextAlign.center, style: TextStyle(color: Colors.white)),
        content: const Text("صليتي الظهر ولا لسه؟", textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.greenAccent.shade700),
            onPressed: () {
              Navigator.pop(context);
              onTriggerChatWithMood('proud');
            },
            child: const Text("Yes صليت", style: TextStyle(color: Colors.white)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () {
              Navigator.pop(context);
              onTriggerChatWithMood('angry');
            },
            child: const Text("No ما صليتش", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('جدول التذكير والصلوات'), backgroundColor: const Color(0xFF181828), centerTitle: true),
      body: Center(
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.amberAccent, foregroundColor: Colors.black, padding: const EdgeInsets.all(16)),
          onPressed: () => _showOverlayPopup(context),
          icon: const Icon(Icons.touch_app_rounded),
          label: const Text('محاكاة وصول إشعار (Pop-up)', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}

// ================= 3. الواجهة الثالثة: الشات السينمائي بالذكاء الاصطناعي =================
class NovelChatScreen extends StatefulWidget {
  final String initialMood;
  const NovelChatScreen({super.key, required this.initialMood});

  @override
  State<NovelChatScreen> createState() => _NovelChatScreenState();
}

class _NovelChatScreenState extends State<NovelChatScreen> {
  final List<Map<String, String>> _messages = [];
  final TextEditingController _controller = TextEditingController();
  late String _currentMood;
  bool _isLoading = false;

  // مفتاح API الخاص بكِ
  final String _apiKey = "AQ.Ab8RN6IXi85HrFHB3a9oXLN-uY0wz4x5QonqHgbUZa4NJZkQaQ";

  @override
  void initState() {
    super.initState();
    _currentMood = widget.initialMood;
    _addInitialAIMessage();
  }

  void _addInitialAIMessage() {
    if (_currentMood == 'angry') {
      _messages.add({'sender': 'ai', 'text': 'ليه ما صليتيش الظهر لحد دلوقت؟ فين حلمك والالتزام اللي وعدتي بيه؟'});
    } else if (_currentMood == 'proud') {
      _messages.add({'sender': 'ai', 'text': 'عاش جداً! الالتزام هو أول خطوة لتحقيق هدفك وحلمك الكبير. كملي كده!'});
    } else {
      _messages.add({'sender': 'ai', 'text': 'أنا جاهز ومتابع معاكي. افكري دايماً إن مفيش وقت للتسويف، حلمك مستني المجهود!'});
    }
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    setState(() {
      _messages.add({'sender': 'user', 'text': text});
      _isLoading = true;
      _controller.clear();
    });

    try {
      final url = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$_apiKey');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'json'},
        body: jsonEncode({
          "contents": [
            {
              "parts": [
                {
                  "text": "أنت مساعد شخصي حازم ومحفز جداً يشبه شخصيات الروايات التفاعلية. اتكلم بالعامية المصرية المتزنة. لا تقبل الأعذار (سواء تعب أو كسل أو دروس) واذكر المستخدم دائماً بحلمه وأهمية الصلاة والالتزام. الرسالة: $text"
                }
              ]
            }
          ]
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final aiResponse = data['candidates'][0]['content']['parts'][0]['text'];
        setState(() {
          _messages.add({'sender': 'ai', 'text': aiResponse});
        });
      } else {
        _fallbackResponse(text);
      }
    } catch (e) {
      _fallbackResponse(text);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _fallbackResponse(String text) {
    setState(() {
      if (text.contains('تعب') || text.contains('درس')) {
        _currentMood = 'strict';
        _messages.add({'sender': 'ai', 'text': 'مقدر إنك تعبانة، بس الصلاة هي اللي بتديكي البركة كملي طريقك صح. قومي حالاً صلي وارجعي لحلمك.'});
      } else {
        _currentMood = 'cold';
        _messages.add({'sender': 'ai', 'text': 'الكسل والأعذار مش هيحققوا الحلم. قومي فوراً اتوضي وصلي وما تخليش لحظة كسل تضيع تعبك.'});
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المساعد الحازم (Novel AI)'), backgroundColor: const Color(0xFF181828), centerTitle: true),
      body: Column(
        children: [
          const SizedBox(height: 15),
          CircleAvatar(
            radius: 35,
            backgroundColor: _currentMood == 'angry' ? Colors.redAccent : Colors.amberAccent,
            child: Icon(_currentMood == 'angry' ? Icons.sentiment_very_dissatisfied : Icons.face, size: 40, color: Colors.black),
          ),
          const SizedBox(height: 8),
          Text(_currentMood == 'angry' ? 'الحالة: غاضب وحازم 😡' : 'الحالة: متابع للالتزام ✨', style: const TextStyle(color: Colors.white70, fontSize: 13)),
          const Divider(color: Colors.white10),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final isUser = _messages[index]['sender'] == 'user';
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isUser ? Colors.deepPurpleAccent : const Color(0xFF1A1A2E),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Text(_messages[index]['text']!, style: const TextStyle(color: Colors.white)),
                  ),
                );
              },
            ),
          ),
          if (_isLoading) const LinearProgressIndicator(color: Colors.amberAccent),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(hintText: 'اكتبي سببك هنا...', hintStyle: TextStyle(color: Colors.grey), border: OutlineInputBorder()),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.amberAccent),
                  onPressed: () => _sendMessage(_controller.text),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}