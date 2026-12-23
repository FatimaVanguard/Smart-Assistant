import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// ======================= الألوان (فاتح / داكن) =======================
class P {
  static bool dark = true;
  static Color bg = const Color(0xFF0B0B14);
  static Color surface = const Color(0xFF14142A);
  static Color card = const Color(0xFF1B1B36);
  static Color text = Colors.white;
  static Color muted = const Color(0x99FFFFFF);
  static Color faint = const Color(0x61FFFFFF);
  static Color line = const Color(0x1FFFFFFF);
  static Color accent = const Color(0xFF8B5CF6);
  static Color gold = const Color(0xFFFFC857);
  static Color heroA = const Color(0xFF4C1D95);
  static Color heroB = const Color(0xFF1E1B4B);
  static const green = Color(0xFF34D399);
  static const red = Color(0xFFF87171);
  static const teal = Color(0xFF2DD4BF);

  static void apply(bool d) {
    dark = d;
    bg = d ? const Color(0xFF0B0B14) : const Color(0xFFF5F3FF);
    surface = d ? const Color(0xFF14142A) : const Color(0xFFFFFFFF);
    card = d ? const Color(0xFF1B1B36) : const Color(0xFFFFFFFF);
    text = d ? Colors.white : const Color(0xFF1E1B3A);
    muted = d ? const Color(0x99FFFFFF) : const Color(0xB31E1B3A);
    faint = d ? const Color(0x61FFFFFF) : const Color(0x731E1B3A);
    line = d ? const Color(0x1FFFFFFF) : const Color(0x1F1E1B3A);
    accent = d ? const Color(0xFF8B5CF6) : const Color(0xFF7C3AED);
    gold = d ? const Color(0xFFFFC857) : const Color(0xFFD97706);
    heroA = d ? const Color(0xFF4C1D95) : const Color(0xFF7C3AED);
    heroB = d ? const Color(0xFF1E1B4B) : const Color(0xFF5B21B6);
  }
}

// ======================= دوال مساعدة =======================
String two(int n) => n.toString().padLeft(2, '0');

int dayDiff(DateTime a, DateTime b) =>
    DateTime.utc(a.year, a.month, a.day).difference(DateTime.utc(b.year, b.month, b.day)).inDays;

String hm(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${two(d.hour)}:${two(d.minute)}';
}

String dueLabel(DateTime d) {
  final diff = dayDiff(d, DateTime.now());
  if (diff == 0) return L.t('d_today');
  if (diff == 1) return L.t('d_tom');
  if (diff == 2) return L.t('d_2');
  if (diff == -1) return L.t('d_yest');
  if (diff < 0) return L.t('d_late', [-diff]);
  if (diff < 7) return L.t('d_in', [diff]);
  return '${d.day}/${d.month}';
}

String prioName(int p) => L.t(p == 2 ? 'p_high' : (p == 1 ? 'p_mid' : 'p_low'));
Color prioColor(int p) => p == 2 ? P.red : (p == 1 ? P.gold : P.teal);

const kCats = ['study', 'worship', 'health', 'work', 'personal'];
const kLegacyCats = {'دراسة': 'study', 'عبادة': 'worship', 'صحة': 'health', 'عمل': 'work', 'شخصي': 'personal'};
const kLangs = {'ar': 'العربية', 'en': 'English', 'hi': 'हिन्दी'};

List<String> catsFor(AppState s) => s.showPrayers ? kCats : kCats.where((c) => c != 'worship').toList();

IconData catIcon(String c) {
  switch (c) {
    case 'study':
      return Icons.menu_book_rounded;
    case 'worship':
      return Icons.self_improvement_rounded;
    case 'health':
      return Icons.favorite_rounded;
    case 'work':
      return Icons.work_rounded;
    default:
      return Icons.person_rounded;
  }
}

BoxDecoration cardDeco({List<Color>? gradient, double radius = 22}) => BoxDecoration(
      color: gradient == null ? P.card : null,
      gradient: gradient == null
          ? null
          : LinearGradient(colors: gradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: P.line),
      boxShadow: P.dark ? null : const [BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 4))],
    );

// ======================= اللغات =======================
// في العربي: {ي|} = للبنت، والفاضي = للولد (بتتبدل تلقائياً حسب اختيار المستخدم)
class L {
  static String lang = 'ar';
  static String gender = 'f';
  static bool get rtl => lang == 'ar';

  static String _g(String s) {
    if (lang != 'ar') return s;
    return s.replaceAllMapped(RegExp(r'\{([^{}|]*)\|([^{}|]*)\}'), (m) => gender == 'f' ? m[1]! : m[2]!);
  }

  static String t(String k, [List<Object> a = const []]) {
    var s = _s[lang]?[k] ?? _s['en']?[k] ?? _s['ar']?[k] ?? k;
    for (var i = 0; i < a.length; i++) {
      s = s.replaceAll('{$i}', '${a[i]}');
    }
    return _g(s);
  }

  static List<String> tips() => (_tips[lang] ?? _tips['en']!).map(_g).toList();

  static const _wd = {
    'ar': ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'],
    'en': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
    'hi': ['सोम', 'मंगल', 'बुध', 'गुरु', 'शुक्र', 'शनि', 'रवि'],
  };
  static String weekday(int w) => (_wd[lang] ?? _wd['en']!)[w - 1];

  static final Map<String, List<String>> _tips = {
    'ar': [
      'ابدأ{ي|} بأصغر خطوة دلوقت؛ البداية هي أصعب جزء.',
      'قاعدة الدقيقتين: لو المهمة أقل من دقيقتين، خلّص{ي|}ها فوراً.',
      'اكتب{ي|} 3 مهام بس تكون الأهم النهاردة، مش 20.',
      'اشتغل{ي|} 25 دقيقة تركيز وبعدها 5 دقايق راحة.',
      'ابعد{ي|} الموبايل عنك وقت المذاكرة أو الشغل.',
      'النوم الكويس بيزوّد تركيزك أكتر من أي منبّه.',
      'اشرب{ي|} مياه وتحرّك{ي|} كل ساعة.',
      'الصلاة في وقتها بتنظّم يومك كله حوالين مواعيد ثابتة.',
      'ابدأ{ي|} بأصعب مهمة وإنت{ي|} لسه نشيط{ة|}.',
      'كافئ{ي|} نفسك بعد كل إنجاز، حتى لو صغير.',
      'الالتزام اليومي الصغير أقوى من حماس يوم واحد.',
      'لو وقعت{ي|}، قوم{ي|} بسرعة. اليوم الضعيف مش نهاية الطريق.',
      'راجع{ي|} حلمك الكبير كل صباح قبل ما تفتح{ي|} الموبايل.',
      'اقسم{ي|} المهمة الكبيرة لخطوات صغيرة وخلّص{ي|}ها واحدة واحدة.',
    ],
    'en': [
      'Start with the smallest step right now. Starting is the hardest part.',
      'Two-minute rule: if a task takes under two minutes, do it immediately.',
      'Pick just 3 important tasks for today, not 20.',
      'Work 25 focused minutes, then rest for 5.',
      'Keep your phone away while you study or work.',
      'Good sleep boosts focus more than any alarm or coffee.',
      'Drink water and move around every hour.',
      'Do your hardest task first, while your energy is high.',
      'Reward yourself after each win, even a small one.',
      'Small daily consistency beats one day of big motivation.',
      'If you slip, get back up fast. One bad day is not the end.',
      'Review your big dream every morning before opening social media.',
      'Break big tasks into small steps and finish them one by one.',
    ],
    'hi': [
      'अभी सबसे छोटा कदम उठाइए. शुरुआत ही सबसे कठिन हिस्सा है.',
      'दो मिनट का नियम: जो काम दो मिनट से कम का हो, उसे तुरंत कर दें.',
      'आज के लिए सिर्फ़ 3 ज़रूरी कार्य चुनें, 20 नहीं.',
      '25 मिनट पूरा ध्यान लगाकर काम करें, फिर 5 मिनट आराम करें.',
      'पढ़ाई या काम के समय फ़ोन को दूर रखें.',
      'अच्छी नींद किसी भी अलार्म या कॉफ़ी से ज़्यादा ध्यान बढ़ाती है.',
      'पानी पीते रहें और हर घंटे थोड़ा चलें.',
      'सबसे कठिन काम पहले करें, जब ऊर्जा ज़्यादा हो.',
      'हर जीत के बाद खुद को इनाम दें, चाहे छोटी ही क्यों न हो.',
      'रोज़ की छोटी निरंतरता, एक दिन के बड़े जोश से ज़्यादा ताक़तवर है.',
      'अगर चूक जाएँ तो जल्दी उठ खड़े हों. एक बुरा दिन अंत नहीं है.',
      'सोशल मीडिया खोलने से पहले हर सुबह अपना बड़ा सपना याद करें.',
      'बड़े कार्य को छोटे चरणों में बाँटें और एक-एक करके पूरा करें.',
    ],
  };

  static final Map<String, Map<String, String>> _s = {
    'ar': {
      'app': 'المساعد الذكي', 'home': 'الرئيسية', 'tasks': 'المهام', 'prayers': 'الصلوات', 'progress': 'تقدمي',
      'chat': 'المساعد', 'tips': 'نصائح', 'settings': 'الإعدادات',
      'g_morning': 'صباح الخير ☀️', 'g_noon': 'نهارك سعيد 🌤️', 'g_eve': 'مساء الخير 🌙',
      'home_title': 'يلا نكمّل الالتزام 💪',
      'hero_0': 'ابدأ{ي|} يومك بأول صلاة', 'hero_n': 'فاضل {0} صلوات، كمّل{ي|}!', 'hero_5': 'يوم مكتمل، ماشاء الله! 🌟',
      'hero_sub': 'كل صلاة في وقتها خطوة ناحية حلمك.', 'hero_sub5': 'حافظ{ي|} على السلسلة وما تكسر{يها|ها}ش.',
      'ht_0': 'ابدأ{ي|} بأول مهمة النهاردة', 'ht_n': 'فاضل {0} مهام، كمّل{ي|}!', 'ht_all': 'خلّصت{ي|} كل مهامك! 🌟',
      'ht_sub': 'خطوة صغيرة كل يوم بتوصّلك لحلمك.',
      'ml_calm': 'أنا معاك{ي|}. يلا نشتغل!', 'ml_happy': 'إنت{ي|} جامد{ة|} النهاردة! كمّل{ي|}!',
      'ml_angry': 'لسه فيه تقصير! مش هسكت!', 'ml_worried': 'فيه مهام متأخرة.. نبدأ بواحدة صغيرة؟',
      'talk_btn': 'اتكلم{ي|} معايا',
      'focus_today': 'تركيز اليوم', 'view_all': 'عرض الكل', 'done_of': 'أنجزت{ي|} {0} من {1} مهمة',
      'no_left': 'مفيش مهام متبقية. ضيف{ي|} مهمة جديدة 🎯', 'new_task': 'مهمة جديدة', 'focus_btn': 'جلسة تركيز',
      'tip_title': 'نصيحة اليوم',
      'my_tasks': 'مهامي', 'done_today': 'منجز اليوم', 'remaining': 'متبقي', 'overdue': 'متأخرة', 'focus': 'تركيز',
      'f_today': 'اليوم', 'f_up': 'القادمة', 'f_done': 'المنجزة', 'f_all': 'الكل', 'all_cats': 'كل التصنيفات',
      'c_study': 'دراسة', 'c_worship': 'عبادة', 'c_health': 'صحة', 'c_work': 'عمل', 'c_personal': 'شخصي',
      'no_tasks': 'مفيش مهام هنا', 'd_today': 'النهاردة', 'd_tom': 'بكرة', 'd_2': 'بعد يومين', 'd_yest': 'امبارح',
      'd_late': 'متأخرة {0} يوم', 'd_in': 'بعد {0} أيام', 'p_high': 'عالية', 'p_mid': 'متوسطة', 'p_low': 'منخفضة',
      'daily_tag': 'يومية',
      'edit_task': 'تعديل المهمة', 'title': 'العنوان', 'title_hint': 'مثال: مذاكرة الفصل الثالث', 'notes': 'ملاحظات',
      'notes_hint': 'تفاصيل إضافية (اختياري)', 'category': 'التصنيف', 'priority': 'الأولوية', 'due': 'الموعد',
      'no_due': 'بدون موعد', 'pick_date': 'اختيار تاريخ', 'daily': 'مهمة يومية (بتتكرر كل يوم)', 'steps': 'الخطوات',
      'add_step': 'ضيف{ي|} خطوة...', 'ai_break': 'قسّمها لخطوات بالذكاء الاصطناعي', 'thinking': 'بفكّر...',
      'focus_on_task': 'ابدأ جلسة تركيز على المهمة دي', 'save': 'حفظ', 'del_q': 'حذف المهمة؟', 'cancel': 'إلغاء',
      'delete': 'حذف', 'deleted': 'تم حذف المهمة', 'undo': 'تراجع', 'need_title': 'اكتب{ي|} عنوان المهمة الأول',
      'need_key': 'ضيف{ي|} مفتاح Gemini الأول من الإعدادات',
      'focus_page': 'جلسة تركيز', 'task_is': 'المهمة: {0}', 'start': 'ابدأ', 'stop_save': 'إيقاف وحفظ اللي خلص',
      'keep_open': 'سيب{ي|} الشاشة مفتوحة أثناء الجلسة.', 'min_short': '{0} د', 'well_done': 'برافو! 🎉',
      'focus_done': 'خلّصت{ي|} {0} دقيقة تركيز. خد{ي|} استراحة قصيرة.', 'ok': 'تمام',
      'prayer_sched': 'جدول الصلوات',
      'prayer_hint': 'المواعيد بتتجاب تلقائي من مدينتك، وتقدر{ي|} تعدّل{ي|}ها بالضغط على الوقت.',
      'next_prayer': 'الصلاة القادمة', 'after_m': 'بعد {0} دقيقة', 'after_hm': 'بعد {0} ساعة و{1} دقيقة',
      'test_alert': 'تجربة التنبيه', 'alert_title': 'تنبيه صلاة {0}', 'did_pray': 'صليت{ي|} {0} ولا لسه؟',
      'yes_prayed': 'صليت', 'not_yet': 'ما صليتش', 'later': 'لاحقاً', 'city': 'المدينة (بالإنجليزي)',
      'country': 'الدولة (بالإنجليزي)', 'fetch': 'هات المواعيد تلقائي', 'fetched': 'تم تحديث المواعيد ✅',
      'fetch_fail': 'مقدرتش أجيب المواعيد. اتأكد{ي|} من اسم المدينة والدولة والنت.', 'pray_on': 'تفعيل قسم الصلوات',
      'c_prayers': 'الصلوات (آخر 7 أيام)', 'c_tasks': 'المهام المنجزة', 'c_focus': 'دقايق التركيز',
      'streak_d': 'أيام متتالية', 'wk_tasks': 'مهام الأسبوع', 'wk_focus': 'تركيز الأسبوع',
      'ip1': '🏆 أسبوع ممتاز في الصلوات! حافظ{ي|} على نفس الإيقاع.',
      'ip2': '👏 أداء كويس، بس لسه فيه فجوات. اختار{ي|} الصلاة اللي بتفوتك أكتر وركّز{ي|} عليها.',
      'ip3': '⚠️ الالتزام متذبذب. حط{ي|} تنبيه قبل كل صلاة وابدأ{ي|} بصلاة ثابتة كل يوم.',
      'ip4': '🚨 الأسبوع ده كان ضعيف. مفيش مشكلة، ابدأ{ي|} النهاردة بصلاة واحدة والباقي هييجي.',
      'it1': '🏆 أسبوع رائع! أنجزت{ي|} مهام كتير، حافظ{ي|} على الإيقاع.',
      'it2': '👏 أداء كويس. جرّب{ي|} تزوّد{ي|} جلسات التركيز.',
      'it3': '⚠️ التقدم متذبذب. اختار{ي|} 3 مهام بس كل يوم وخلّص{ي|}هم.',
      'it4': '🚨 الأسبوع ده هادي. ابدأ{ي|} بمهمة واحدة صغيرة النهاردة.',
      'bot_name': 'شرارة', 'status': 'الحالة: {0}', 'm_calm': 'متابع وحازم', 'm_happy': 'فرحان بيك{ي|}',
      'm_angry': 'غاضب منك{ي|}', 'm_worried': 'قلقان عليك{ي|}',
      'q1': 'خطة يومي', 'q1t': 'اعمل لي خطة ليومي حسب مهامي', 'q2': 'حفّزني', 'q2t': 'محتاج{ة|} تحفيز دلوقت',
      'q3': 'تعبان{ة|}', 'q3t': 'أنا تعبان{ة|} النهاردة', 'q4': 'مش قادر{ة|} أبدأ', 'q4t': 'مش قادر{ة|} أبدأ',
      'type_hint': 'اكتب{ي|} السبب أو اسأل{ي|}...',
      'no_key': 'الذكاء الاصطناعي مش مفعّل. اضغط{ي|} هنا وضيف{ي|} مفتاح Gemini.',
      'off_tired': 'مقدّر إنك تعبان{ة|}، بس ابدأ{ي|} بخطوة صغيرة جداً وبعدين ريّح{ي|}. (فعّل{ي|} الذكاء الاصطناعي من الإعدادات عشان أكلمك بجد)',
      'off_motiv': 'فاكر{ة|} ليه بدأت{ي|}؟ حلمك أكبر من لحظة الكسل دي. ابدأ{ي|} دلوقت بخطوة واحدة.',
      'off_other': 'الأعذار مش هتحقق الحلم. ابدأ{ي|} بأصغر مهمة قدامك دلوقت. (فعّل{ي|} الذكاء الاصطناعي من الإعدادات)',
      'open_calm': 'أنا متابع معاك{ي|}. مفيش وقت للتسويف، حلمك مستني المجهود!',
      'open_happy': 'عاش جداً! الالتزام هو أول خطوة لحلمك الكبير. كمّل{ي|} كده! 🌟',
      'open_angry': 'إيه ده؟! فين الالتزام اللي وعدت{ي|} بيه؟ قول{ي|} لي السبب الحقيقي.',
      'open_worried': 'أنا قلقان عليك{ي|}... فيه مهام متأخرة. نبدأ بأصغر واحدة سوا؟',
      'language': 'اللغة', 'theme': 'المظهر', 'th_sys': 'تلقائي', 'th_light': 'فاتح', 'th_dark': 'داكن',
      'gender': 'أنا', 'g_f': 'بنت', 'g_m': 'ولد', 'ai_key': 'مفتاح Gemini API', 'key_hint': 'الصق{ي|} المفتاح هنا',
      'key_note': 'من Google AI Studio (aistudio.google.com). المفتاح بيتحفظ على جهازك بس.',
      'test': 'اختبار الاتصال', 'testing': 'بجرّب...', 'works': 'شغّال ✅  الرد: {0}', 'clear_chat': 'مسح المحادثة',
      'about': 'عن التطبيق', 'about_txt': 'مساعد شخصي بيتابع التزامك ومهامك بالذكاء الاصطناعي، وبيتفاعل معاك بمزاج حقيقي.',
      'welcome': 'أهلاً وسهلاً! 👋', 'welcome_sub': 'جهّز تطبيقك في ثواني', 'lets_go': 'يلا نبدأ', 'saved': 'تم الحفظ ✅',
      'cheer1': 'برافو! 🎉', 'cheer2': 'ممتاز! 🌟', 'cheer3': 'عاش! 💪', 'cheer4': 'إنجاز جديد! 🏆',
      'cheer_prayers': 'كمّلت{ي|} صلواتك النهاردة! 🌸',
      'e_nokey': 'مفيش مفتاح Gemini. ضيف{ي|}ه من الإعدادات.',
      'e_badkey': 'المفتاح غلط أو منتهي. اعمل{ي|} مفتاح جديد من Google AI Studio.',
      'e_denied': 'المفتاح مش مقبول أو ممنوع. اتأكد{ي|} إنه من Google AI Studio.',
      'e_quota': 'وصلت{ي|} للحد المجاني حالياً. استن{ي|} دقيقة وجرّب{ي|} تاني.',
      'e_unavail': 'الخدمة مش متاحة دلوقت (خطأ {0}). جرّب{ي|} بعد شوية.', 'e_http': 'حصل خطأ من الخدمة ({0}). {1}',
      'e_blocked': 'الرد اتحجب أو جه فاضي. جرّب{ي|} صياغة تانية.', 'e_empty': 'الرد جه فاضي. جرّب{ي|} تاني.',
      'e_timeout': 'الاتصال بطيء ومفيش رد. جرّب{ي|} تاني.', 'e_net': 'مفيش اتصال بالإنترنت أو حصلت مشكلة في الشبكة.',
      'e_unexp': 'حصل خطأ غير متوقع. جرّب{ي|} تاني.', 'e_parse': 'مقدرتش أفهم رد المساعد. جرّب{ي|} تاني.',
      'e_all': 'تعذّر الاتصال بالمساعد. جرّب{ي|} تاني.',
    },
    'en': {
      'app': 'Smart Assistant', 'home': 'Home', 'tasks': 'Tasks', 'prayers': 'Prayers', 'progress': 'Progress',
      'chat': 'Assistant', 'tips': 'Tips', 'settings': 'Settings',
      'g_morning': 'Good morning ☀️', 'g_noon': 'Good afternoon 🌤️', 'g_eve': 'Good evening 🌙',
      'home_title': "Let's keep the discipline 💪",
      'ht_0': 'Start with your first task today', 'ht_n': '{0} tasks left, keep going!', 'ht_all': 'All tasks done! 🌟',
      'ht_sub': 'A small step every day gets you to your dream.',
      'ml_calm': 'I am with you. Let us get to work!', 'ml_happy': 'You are on fire today! Keep going!',
      'ml_angry': 'You are slacking! I will not stay quiet!', 'ml_worried': 'Some tasks are overdue... start with a small one?',
      'talk_btn': 'Talk to me',
      'focus_today': "Today's focus", 'view_all': 'View all', 'done_of': 'Done {0} of {1} tasks',
      'no_left': 'No tasks left. Add a new one 🎯', 'new_task': 'New task', 'focus_btn': 'Focus session',
      'tip_title': 'Tip of the day',
      'my_tasks': 'My tasks', 'done_today': 'Done today', 'remaining': 'Left', 'overdue': 'Overdue', 'focus': 'Focus',
      'f_today': 'Today', 'f_up': 'Upcoming', 'f_done': 'Done', 'f_all': 'All', 'all_cats': 'All categories',
      'c_study': 'Study', 'c_worship': 'Worship', 'c_health': 'Health', 'c_work': 'Work', 'c_personal': 'Personal',
      'no_tasks': 'No tasks here', 'd_today': 'Today', 'd_tom': 'Tomorrow', 'd_2': 'In 2 days', 'd_yest': 'Yesterday',
      'd_late': '{0} days late', 'd_in': 'In {0} days', 'p_high': 'High', 'p_mid': 'Medium', 'p_low': 'Low',
      'daily_tag': 'Daily',
      'edit_task': 'Edit task', 'title': 'Title', 'title_hint': 'e.g. Study chapter 3', 'notes': 'Notes',
      'notes_hint': 'Extra details (optional)', 'category': 'Category', 'priority': 'Priority', 'due': 'Due date',
      'no_due': 'No date', 'pick_date': 'Pick a date', 'daily': 'Daily task (repeats every day)', 'steps': 'Steps',
      'add_step': 'Add a step...', 'ai_break': 'Break it into steps with AI', 'thinking': 'Thinking...',
      'focus_on_task': 'Start a focus session on this task', 'save': 'Save', 'del_q': 'Delete this task?',
      'cancel': 'Cancel', 'delete': 'Delete', 'deleted': 'Task deleted', 'undo': 'Undo',
      'need_title': 'Write a task title first', 'need_key': 'Add your Gemini key in Settings first',
      'focus_page': 'Focus session', 'task_is': 'Task: {0}', 'start': 'Start', 'stop_save': 'Stop and save progress',
      'keep_open': 'Keep the screen on during the session.', 'min_short': '{0} min', 'well_done': 'Well done! 🎉',
      'focus_done': 'You focused for {0} minutes. Take a short break.', 'ok': 'OK',
      'c_tasks': 'Completed tasks', 'c_focus': 'Focus minutes', 'streak_d': 'Day streak',
      'wk_tasks': 'Tasks this week', 'wk_focus': 'Focus this week',
      'it1': '🏆 Great week! You completed lots of tasks. Keep the rhythm.',
      'it2': '👏 Good work. Try adding more focus sessions.',
      'it3': '⚠️ Progress is uneven. Pick just 3 tasks a day and finish them.',
      'it4': '🚨 A quiet week. Start with one small task today.',
      'bot_name': 'Spark', 'status': 'Mood: {0}', 'm_calm': 'Watching closely', 'm_happy': 'Proud of you',
      'm_angry': 'Upset with you', 'm_worried': 'Worried about you',
      'q1': 'Plan my day', 'q1t': 'Make me a plan for my day based on my tasks', 'q2': 'Motivate me',
      'q2t': 'I need motivation right now', 'q3': 'I am tired', 'q3t': 'I am tired today', 'q4': 'Cannot start',
      'q4t': 'I cannot get started', 'type_hint': 'Write your reason or ask...',
      'no_key': 'AI is off. Tap here and add your Gemini key.',
      'off_tired': 'I get that you are tired, but take one tiny step first, then rest. (Turn on AI in Settings so we can really talk)',
      'off_motiv': 'Remember why you started? Your dream is bigger than this lazy moment. Take one step now.',
      'off_other': 'Excuses will not build your dream. Start with the smallest task now. (Turn on AI in Settings)',
      'open_calm': 'I am watching and I am with you. No time to procrastinate, your dream is waiting for effort!',
      'open_happy': 'Awesome! Discipline is the first step to your big dream. Keep it up! 🌟',
      'open_angry': 'What is this?! Where is the discipline you promised? Tell me the real reason.',
      'open_worried': 'I am worried about you... some tasks are overdue. Shall we start with the smallest one together?',
      'language': 'Language', 'theme': 'Theme', 'th_sys': 'Auto', 'th_light': 'Light', 'th_dark': 'Dark',
      'gender': 'I am', 'g_f': 'Girl', 'g_m': 'Boy', 'ai_key': 'Gemini API key', 'key_hint': 'Paste the key here',
      'key_note': 'Get it from Google AI Studio (aistudio.google.com). The key is stored on your device only.',
      'test': 'Test connection', 'testing': 'Testing...', 'works': 'Working ✅  Reply: {0}', 'clear_chat': 'Clear chat',
      'about': 'About', 'about_txt': 'A personal assistant that tracks your discipline and tasks with AI and reacts with real moods.',
      'welcome': 'Welcome! 👋', 'welcome_sub': 'Set up your app in seconds', 'lets_go': "Let's go", 'saved': 'Saved ✅',
      'cheer1': 'Well done! 🎉', 'cheer2': 'Excellent! 🌟', 'cheer3': 'Nice one! 💪', 'cheer4': 'New achievement! 🏆',
      'e_nokey': 'No Gemini key found. Add it in Settings.',
      'e_badkey': 'The key is wrong or expired. Create a new one in Google AI Studio.',
      'e_denied': 'The key was rejected. Make sure it comes from Google AI Studio.',
      'e_quota': 'You hit the free limit for now. Wait a minute and try again.',
      'e_unavail': 'Service unavailable right now (error {0}). Try again shortly.', 'e_http': 'Service error ({0}). {1}',
      'e_blocked': 'The reply was blocked or empty. Try rephrasing.', 'e_empty': 'The reply came back empty. Try again.',
      'e_timeout': 'Connection is slow and there was no reply. Try again.',
      'e_net': 'No internet connection or a network problem.', 'e_unexp': 'Unexpected error. Try again.',
      'e_parse': 'I could not understand the reply. Try again.', 'e_all': 'Could not reach the assistant. Try again.',
    },
    'hi': {
      'app': 'स्मार्ट असिस्टेंट', 'home': 'होम', 'tasks': 'कार्य', 'prayers': 'नमाज़', 'progress': 'प्रगति',
      'chat': 'असिस्टेंट', 'tips': 'सुझाव', 'settings': 'सेटिंग्स',
      'g_morning': 'सुप्रभात ☀️', 'g_noon': 'शुभ दोपहर 🌤️', 'g_eve': 'शुभ संध्या 🌙',
      'home_title': 'चलिए अनुशासन जारी रखें 💪',
      'ht_0': 'आज का पहला कार्य शुरू करें', 'ht_n': '{0} कार्य बाकी हैं, चलते रहिए!',
      'ht_all': 'आपने सारे कार्य पूरे कर लिए! 🌟', 'ht_sub': 'हर दिन एक छोटा कदम आपको सपने तक पहुँचाता है.',
      'ml_calm': 'मैं आपके साथ हूँ. चलिए काम करें!', 'ml_happy': 'आज आप कमाल हैं! जारी रखिए!',
      'ml_angry': 'अभी भी कमी है! मैं चुप नहीं रहूँगा!', 'ml_worried': 'कुछ कार्य लेट हो गए हैं.. छोटे से शुरू करें?',
      'talk_btn': 'मुझसे बात करें',
      'focus_today': 'आज का फ़ोकस', 'view_all': 'सब देखें', 'done_of': '{1} में से {0} कार्य पूरे',
      'no_left': 'कोई कार्य बाकी नहीं. नया कार्य जोड़ें 🎯', 'new_task': 'नया कार्य', 'focus_btn': 'फ़ोकस सत्र',
      'tip_title': 'आज की सलाह',
      'my_tasks': 'मेरे कार्य', 'done_today': 'आज पूरे', 'remaining': 'बाकी', 'overdue': 'लेट', 'focus': 'फ़ोकस',
      'f_today': 'आज', 'f_up': 'आगामी', 'f_done': 'पूरे हुए', 'f_all': 'सभी', 'all_cats': 'सभी श्रेणियाँ',
      'c_study': 'पढ़ाई', 'c_worship': 'इबादत', 'c_health': 'सेहत', 'c_work': 'काम', 'c_personal': 'निजी',
      'no_tasks': 'यहाँ कोई कार्य नहीं', 'd_today': 'आज', 'd_tom': 'कल', 'd_2': 'परसों', 'd_yest': 'बीता कल',
      'd_late': '{0} दिन लेट', 'd_in': '{0} दिन में', 'p_high': 'ऊँची', 'p_mid': 'मध्यम', 'p_low': 'कम',
      'daily_tag': 'रोज़ाना',
      'edit_task': 'कार्य संपादित करें', 'title': 'शीर्षक', 'title_hint': 'जैसे: तीसरा अध्याय पढ़ना', 'notes': 'नोट्स',
      'notes_hint': 'अतिरिक्त विवरण (वैकल्पिक)', 'category': 'श्रेणी', 'priority': 'प्राथमिकता', 'due': 'समय-सीमा',
      'no_due': 'कोई तारीख नहीं', 'pick_date': 'तारीख चुनें', 'daily': 'रोज़ाना का कार्य (हर दिन दोहराएँ)',
      'steps': 'चरण', 'add_step': 'चरण जोड़ें...', 'ai_break': 'AI से चरणों में बाँटें', 'thinking': 'सोच रहा हूँ...',
      'focus_on_task': 'इस कार्य पर फ़ोकस सत्र शुरू करें', 'save': 'सहेजें', 'del_q': 'कार्य हटाएँ?', 'cancel': 'रद्द करें',
      'delete': 'हटाएँ', 'deleted': 'कार्य हटा दिया गया', 'undo': 'वापस लाएँ', 'need_title': 'पहले कार्य का शीर्षक लिखें',
      'need_key': 'पहले सेटिंग्स में Gemini कुंजी जोड़ें',
      'focus_page': 'फ़ोकस सत्र', 'task_is': 'कार्य: {0}', 'start': 'शुरू करें', 'stop_save': 'रोकें और जितना हुआ सहेजें',
      'keep_open': 'सत्र के दौरान स्क्रीन चालू रखें.', 'min_short': '{0} मि', 'well_done': 'शाबाश! 🎉',
      'focus_done': 'आपने {0} मिनट फ़ोकस किया. थोड़ा आराम करें.', 'ok': 'ठीक है',
      'c_tasks': 'पूरे हुए कार्य', 'c_focus': 'फ़ोकस मिनट', 'streak_d': 'लगातार दिन',
      'wk_tasks': 'इस हफ़्ते के कार्य', 'wk_focus': 'इस हफ़्ते का फ़ोकस',
      'it1': '🏆 शानदार हफ़्ता! आपने बहुत कार्य पूरे किए, यही लय बनाए रखें.',
      'it2': '👏 अच्छा प्रदर्शन. फ़ोकस सत्र थोड़े बढ़ाकर देखें.',
      'it3': '⚠️ प्रगति ऊपर-नीचे है. रोज़ सिर्फ़ 3 कार्य चुनें और पूरे करें.',
      'it4': '🚨 यह हफ़्ता शांत रहा. आज सिर्फ़ एक छोटे कार्य से शुरुआत करें.',
      'bot_name': 'चिंगारी', 'status': 'स्थिति: {0}', 'm_calm': 'सतर्क और सख़्त', 'm_happy': 'आपसे खुश',
      'm_angry': 'आपसे नाराज़', 'm_worried': 'आपकी चिंता है',
      'q1': 'दिन की योजना', 'q1t': 'मेरे कार्यों के हिसाब से आज की योजना बनाओ', 'q2': 'प्रेरित करो',
      'q2t': 'मुझे अभी प्रेरणा चाहिए', 'q3': 'थकान', 'q3t': 'आज मुझे बहुत थकान है',
      'q4': 'शुरू करने में मुश्किल', 'q4t': 'मुझे शुरू करने में मुश्किल हो रही है',
      'type_hint': 'कारण लिखें या पूछें...', 'no_key': 'AI चालू नहीं है. यहाँ टैप करके Gemini कुंजी जोड़ें.',
      'off_tired': 'आपकी थकान समझता हूँ, पर बस एक बहुत छोटा कदम उठाइए, फिर आराम. (असली बातचीत के लिए सेटिंग्स में AI चालू करें)',
      'off_motiv': 'याद है आपने क्यों शुरू किया था? आपका सपना इस आलस से बड़ा है. अभी एक कदम उठाइए.',
      'off_other': 'बहाने सपना पूरा नहीं करते. अभी सबसे छोटे कार्य से शुरू कीजिए. (सेटिंग्स में AI चालू करें)',
      'open_calm': 'मैं आपके साथ हूँ. आलस की कोई जगह नहीं, आपका सपना मेहनत का इंतज़ार कर रहा है!',
      'open_happy': 'शाबाश! अनुशासन ही बड़े सपने की पहली सीढ़ी है. ऐसे ही चलते रहिए! 🌟',
      'open_angry': 'ये क्या?! जो वादा किया था वो अनुशासन कहाँ गया? मुझे असली वजह बताइए.',
      'open_worried': 'मुझे आपकी चिंता हो रही है... कुछ कार्य लेट हैं. सबसे छोटे से साथ शुरू करें?',
      'language': 'भाषा', 'theme': 'थीम', 'th_sys': 'ऑटो', 'th_light': 'लाइट', 'th_dark': 'डार्क', 'gender': 'मैं हूँ',
      'g_f': 'लड़की', 'g_m': 'लड़का', 'ai_key': 'Gemini API कुंजी', 'key_hint': 'कुंजी यहाँ पेस्ट करें',
      'key_note': 'Google AI Studio (aistudio.google.com) से लें. कुंजी सिर्फ़ आपके फ़ोन में सेव रहती है.',
      'test': 'कनेक्शन टेस्ट', 'testing': 'जाँच रहा हूँ...', 'works': 'चल रहा है ✅  जवाब: {0}',
      'clear_chat': 'चैट साफ़ करें', 'about': 'ऐप के बारे में',
      'about_txt': 'AI से आपके अनुशासन और कार्यों पर नज़र रखने वाला निजी सहायक, जो असली मूड के साथ प्रतिक्रिया देता है.',
      'welcome': 'स्वागत है! 👋', 'welcome_sub': 'कुछ सेकंड में ऐप तैयार करें', 'lets_go': 'चलिए शुरू करें',
      'saved': 'सेव हो गया ✅',
      'cheer1': 'शाबाश! 🎉', 'cheer2': 'बहुत बढ़िया! 🌟', 'cheer3': 'वाह! 💪', 'cheer4': 'नई उपलब्धि! 🏆',
      'e_nokey': 'Gemini कुंजी नहीं मिली. सेटिंग्स से जोड़ें.',
      'e_badkey': 'कुंजी गलत या एक्सपायर है. Google AI Studio से नई बनाएँ.',
      'e_denied': 'कुंजी स्वीकार नहीं हुई. जाँचें कि वह Google AI Studio से है.',
      'e_quota': 'फ़िलहाल मुफ़्त सीमा पूरी हो गई. एक मिनट बाद फिर कोशिश करें.',
      'e_unavail': 'सेवा अभी उपलब्ध नहीं (त्रुटि {0}). थोड़ी देर बाद कोशिश करें.', 'e_http': 'सेवा से त्रुटि ({0}). {1}',
      'e_blocked': 'जवाब ब्लॉक हुआ या खाली आया. दूसरे शब्दों में कोशिश करें.', 'e_empty': 'जवाब खाली आया. फिर कोशिश करें.',
      'e_timeout': 'कनेक्शन धीमा है, जवाब नहीं आया. फिर कोशिश करें.',
      'e_net': 'इंटरनेट नहीं है या नेटवर्क में समस्या है.', 'e_unexp': 'अनपेक्षित त्रुटि. फिर कोशिश करें.',
      'e_parse': 'जवाब समझ नहीं पाया. फिर कोशिश करें.', 'e_all': 'असिस्टेंट से जुड़ नहीं पाया. फिर कोशिश करें.',
    },
  };
}

// ======================= النماذج =======================
class ChatMsg {
  final String sender; // user | ai | err
  final String text;
  final int ms;
  ChatMsg(this.sender, this.text, [int? ms]) : ms = ms ?? DateTime.now().millisecondsSinceEpoch;
  Map<String, dynamic> toJson() => {'s': sender, 't': text, 'ms': ms};
  factory ChatMsg.fromJson(Map<String, dynamic> j) =>
      ChatMsg(j['s'] as String, j['t'] as String, (j['ms'] as int?) ?? 0);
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
  int priority;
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
    this.category = 'personal',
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

  factory Task.fromJson(Map<String, dynamic> j) {
    final rawCat = (j['cat'] as String?) ?? 'personal';
    return Task(
      id: j['id'] as String,
      title: j['title'] as String,
      note: (j['note'] as String?) ?? '',
      category: kLegacyCats[rawCat] ?? rawCat,
      priority: (j['pri'] as int?) ?? 1,
      due: j['due'] == null ? null : DateTime.parse(j['due'] as String),
      done: (j['done'] as bool?) ?? false,
      daily: (j['daily'] as bool?) ?? false,
      created: j['created'] == null ? null : DateTime.parse(j['created'] as String),
      doneAt: j['doneAt'] == null ? null : DateTime.parse(j['doneAt'] as String),
      focusMin: (j['focus'] as int?) ?? 0,
      subs: ((j['subs'] as List?) ?? <dynamic>[]).map((e) => SubTask.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

String taskLine(Task t) {
  final due = t.due == null ? '' : ', ${dueLabel(t.due!)}';
  return '- ${t.title} (${prioName(t.priority)}$due)';
}

// ======================= الذكاء الاصطناعي =======================
class AiException implements Exception {
  final String message;
  final bool retryNext;
  AiException(this.message, {this.retryNext = false});
  @override
  String toString() => message;
}

class AiService {
  static const fallbackModels = ['gemini-flash-latest', 'gemini-2.5-flash', 'gemini-2.0-flash'];
  static List<String> _found = [];
  static String _foundFor = '';

  static Future<List<String>> _models(String key) async {
    if (_foundFor == key && _found.isNotEmpty) return _found;
    final out = <String>[];
    try {
      final res = await http
          .get(
            Uri.parse('https://generativelanguage.googleapis.com/v1beta/models?pageSize=200'),
            headers: {'x-goog-api-key': key},
          )
          .timeout(const Duration(seconds: 20));
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        for (final m in (data['models'] as List? ?? <dynamic>[])) {
          if (m is! Map) continue;
          final methods = (m['supportedGenerationMethods'] as List?) ?? <dynamic>[];
          final name = (m['name'] ?? '').toString().replaceFirst('models/', '');
          final ok = methods.contains('generateContent') &&
              name.startsWith('gemini') &&
              name.contains('flash') &&
              !RegExp(r'image|tts|live|audio|embedding|lite|preview|exp|thinking').hasMatch(name);
          if (ok) out.add(name);
        }
      }
    } catch (_) {}
    out.sort((a, b) => b.compareTo(a));
    final seen = <String>{};
    final all = <String>[...out, ...fallbackModels].where(seen.add).toList();
    if (out.isNotEmpty) {
      _found = all;
      _foundFor = key;
    }
    return all;
  }

  static Future<String> generate({
    required String apiKey,
    required String system,
    required List<Map<String, dynamic>> contents,
    double temperature = 0.9,
    int maxTokens = 2048,
    bool json = false,
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty) throw AiException(L.t('e_nokey'));
    AiException? last;
    final list = await _models(key);
    for (final model in list.take(4)) {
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
          if (code == 400 && msg.contains('API key')) throw AiException('${L.t('e_badkey')}\n$msg');
          if (code == 401 || code == 403) throw AiException('${L.t('e_denied')}\n$msg');
          if (code == 429) throw AiException(L.t('e_quota'), retryNext: true);
          if (code == 404 || code >= 500) {
            throw AiException(L.t('e_http', [code, msg]), retryNext: true);
          }
          throw AiException(L.t('e_http', [code, msg]));
        }

        final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final cands = data['candidates'];
        if (cands is! List || cands.isEmpty) throw AiException(L.t('e_blocked'));
        final content = cands[0]['content'];
        final parts = content is Map ? content['parts'] : null;
        if (parts is! List) throw AiException(L.t('e_empty'));
        final text = parts
            .map((p) => (p is Map && p['thought'] != true) ? (p['text'] ?? '').toString() : '')
            .join()
            .trim();
        if (text.isEmpty) throw AiException(L.t('e_empty'));
        return text;
      } on AiException catch (e) {
        if (e.retryNext) {
          last = e;
          continue;
        }
        rethrow;
      } on TimeoutException {
        last = AiException(L.t('e_timeout'));
      } catch (_) {
        last = AiException(L.t('e_net'));
      }
    }
    throw last ?? AiException(L.t('e_all'));
  }
  
  static Future<List<String>> breakdown(String apiKey, String title, String note) async {
    final langName = L.lang == 'ar' ? 'Egyptian Arabic dialect' : (L.lang == 'hi' ? 'Hindi' : 'English');
    final out = await generate(
      apiKey: apiKey,
      system: 'You are a planning assistant. Break the task into 3 to 7 small, practical steps, each one a short '
          'sentence written in $langName. Return ONLY a JSON array of strings, for example ["step 1","step 2"].',
      contents: [
        {
          'role': 'user',
          'parts': [
            {'text': 'Task: $title${note.isEmpty ? '' : '\nDetails: $note'}'}
          ]
        }
      ],
      temperature: 0.4,
      json: true,
    );
    final a = out.indexOf('[');
    final b = out.lastIndexOf(']');
    if (a < 0 || b <= a) throw AiException(L.t('e_parse'));
    try {
      final list = jsonDecode(out.substring(a, b + 1)) as List;
      final res = list.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).take(8).toList();
      if (res.isEmpty) throw AiException(L.t('e_parse'));
      return res;
    } on FormatException {
      throw AiException(L.t('e_parse'));
    }
  }
}

// ======================= الحالة العامة =======================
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
  String lang = 'ar';
  String gender = 'f';
  String themeMode = 'dark'; // dark | light | system
  bool prayersEnabled = true;
  bool onboarded = false;
  String city = 'Cairo';
  String country = 'Egypt';
  int tab = 0;
  final Set<String> alerted = {};
  List<String> prayerTimes = ['05:00', '12:00', '15:30', '18:00', '19:30'];
  Map<String, List<int>> log = {};
  Map<String, int> taskLog = {};
  Map<String, int> focusLog = {};
  List<Task> tasks = [];
  List<ChatMsg> messages = [];
  String apiKey = '';
  String mood = 'calm'; // calm | happy | angry | worried

  static String keyOf(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';
  static DateTime dayBefore(DateTime d) => DateTime(d.year, d.month, d.day - 1);

  bool get showPrayers => lang == 'ar' && prayersEnabled;

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    apiKey = _p.getString('api_key') ?? '';
    lang = _p.getString('lang') ?? 'ar';
    gender = _p.getString('gender') ?? 'f';
    themeMode = _p.getString('theme') ?? 'dark';
    prayersEnabled = _p.getBool('pray_on') ?? true;
    onboarded = _p.getBool('onboarded') ?? false;
    city = _p.getString('city') ?? 'Cairo';
    country = _p.getString('country') ?? 'Egypt';
    L.lang = lang;
    L.gender = gender;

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
    _rollover();
    mood = overdueCount > 0 ? 'worried' : 'calm';
    if (messages.isEmpty) messages.add(ChatMsg('ai', openingLine(mood)));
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
    _p.setString('lang', lang);
    _p.setString('gender', gender);
    _p.setString('theme', themeMode);
    _p.setBool('pray_on', prayersEnabled);
    _p.setBool('onboarded', onboarded);
    _p.setString('city', city);
    _p.setString('country', country);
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

  // ---------- الإعدادات ----------
  void setLang(String l) {
    lang = l;
    L.lang = l;
    if (tab == 2 && !showPrayers) tab = 0;
    _commit();
  }

  void setGender(String g) {
    gender = g;
    L.gender = g;
    _commit();
  }

  void setThemeMode(String m) {
    themeMode = m;
    _commit();
  }

  void setPrayersEnabled(bool v) {
    prayersEnabled = v;
    if (tab == 2 && !showPrayers) tab = 0;
    _commit();
  }

  void setProfile(String l, String g) {
    lang = l;
    gender = g;
    L.lang = l;
    L.gender = g;
    onboarded = true;
    _commit();
  }

  void setCityCountry(String c, String k) {
    if (c.isNotEmpty) city = c;
    if (k.isNotEmpty) country = k;
    _commit();
  }

  void setTab(int i) {
    tab = i;
    notifyListeners();
  }

  void setApiKey(String k) {
    apiKey = k.trim();
    _commit();
  }

  // ---------- الصلوات ----------
  bool isDone(int i, [DateTime? d]) => (log[keyOf(d ?? DateTime.now())] ?? const <int>[]).contains(i);
  int countFor(DateTime d) => (log[keyOf(d)] ?? const <int>[]).length;
  int get todayCount => countFor(DateTime.now());

  void setPrayer(int i, bool value) {
    final k = keyOf(DateTime.now());
    final set = (log[k] ?? <int>[]).toSet();
    value ? set.add(i) : set.remove(i);
    log[k] = set.toList()..sort();
    if (value) mood = 'happy';
    _commit();
  }

  void togglePrayer(int i) => setPrayer(i, !isDone(i));

  void setTime(int i, String v) {
    prayerTimes[i] = v;
    _commit();
  }

  Future<bool> fetchPrayerTimes() async {
    try {
      final uri = Uri.https('api.aladhan.com', '/v1/timingsByCity', {'city': city, 'country': country, 'method': '5'});
      final res = await http.get(uri).timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) return false;
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      final tm = data['data']['timings'] as Map<String, dynamic>;
      String c(String k) => (tm[k] as String).substring(0, 5);
      prayerTimes = [c('Fajr'), c('Dhuhr'), c('Asr'), c('Maghrib'), c('Isha')];
      _commit();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ---------- الإحصائيات ----------
  bool goalMet(DateTime d) => showPrayers ? countFor(d) == 5 : (taskLog[keyOf(d)] ?? 0) >= 1;

  int get streak {
    var d = DateTime.now();
    var s = 0;
    if (!goalMet(d)) d = dayBefore(d);
    while (goalMet(d) && s < 3650) {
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

  // ---------- المهام ----------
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
      mood = 'happy';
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

  // ---------- المحادثة والمزاج ----------
  static String openingLine(String mood) => L.t('open_$mood');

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

  String aiSystemPrompt() {
    final now = DateTime.now();
    final langName = lang == 'ar' ? 'Egyptian Arabic dialect (العامية المصرية)' : (lang == 'hi' ? 'Hindi' : 'English');
    final who = gender == 'f' ? 'a girl' : 'a boy';
    final pending = todayTasks.take(8).map(taskLine).join('\n');
    final b = StringBuffer();
    b.writeln('You are "${L.t('bot_name')}", a small, cute but firm accountability buddy inside a productivity app. '
        'The user is $who. Always reply in $langName and address the user with the correct grammatical gender.');
    b.writeln('Be warm, expressive and playful like a character in an interactive novel, never robotic. '
        'Do not accept empty excuses (laziness, procrastination), but acknowledge real tiredness kindly and give one tiny first step. '
        'Keep replies short (2 to 4 sentences) unless asked for a plan; plans are ordered bullet points with times. '
        'Remind the user of their dream and goals. If the user seems genuinely distressed, drop the firmness, '
        'be gentle and encourage them to talk to someone close to them.');
    b.writeln('START every reply with exactly one mood tag: [MOOD:calm], [MOOD:happy], [MOOD:angry] or [MOOD:worried], '
        'showing how you feel about what the user just said or did (happy when they achieve or commit, angry when they '
        'make excuses or skip duties, worried when they are tired or overwhelmed, calm otherwise). Then write the reply.');
    b.writeln('Current local time: ${hm(now.millisecondsSinceEpoch)}, date ${keyOf(now)}. User messages are prefixed with '
        'their send time like [14:05]; use it to understand the time of day but never copy that prefix into your reply.');
    if (showPrayers) {
      final done = [for (var i = 0; i < 5; i++) if (isDone(i)) prayerNames[i]];
      b.writeln('The user values the five daily prayers. Prayers done today: ${done.isEmpty ? "none yet" : done.join(", ")} '
          '(${done.length}/5). Remind them gently but firmly when relevant.');
    } else {
      b.writeln('Do not mention prayers or religion unless the user brings it up.');
    }
    b.writeln('Streak: $streak days. Overdue tasks: $overdueCount. Tasks done today: $doneToday.');
    b.writeln('Pending tasks today:\n${pending.isEmpty ? "none" : pending}');
    return b.toString();
  }
}

// ======================= الشخصية المتفاعلة (تصميم أصلي) =======================
class Mascot extends StatefulWidget {
  final String mood;
  final double size;
  const Mascot({super.key, required this.mood, this.size = 96});

  @override
  State<Mascot> createState() => _MascotState();
}

class _MascotState extends State<Mascot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(widget.mood),
      tween: Tween(begin: 0.75, end: 1.0),
      duration: const Duration(milliseconds: 600),
      curve: Curves.elasticOut,
      builder: (_, v, child) => Transform.scale(scale: v, child: child),
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(painter: MascotPainter(widget.mood, _c.value)),
        ),
      ),
    );
  }
}

class MascotPainter extends CustomPainter {
  final String mood;
  final double t;
  MascotPainter(this.mood, this.t);

  List<Color> _body() {
    switch (mood) {
      case 'happy':
        return const [Color(0xFF6EE7B7), Color(0xFF10B981)];
      case 'angry':
        return const [Color(0xFFFCA5A5), Color(0xFFDC2626)];
      case 'worried':
        return const [Color(0xFFFDE68A), Color(0xFFF59E0B)];
      default:
        return const [Color(0xFFC4B5FD), Color(0xFF7C3AED)];
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final c = _body();
    const ink = Color(0xFF1E1B3A);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(s * 0.5, s * 0.95), width: s * 0.5, height: s * 0.06),
      Paint()..color = const Color(0x33000000),
    );
    canvas.save();
    canvas.translate(0, sin(t * 2 * pi) * s * 0.022);

    final stem = Paint()
      ..color = c[1]
      ..strokeWidth = s * 0.03
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(s * 0.5, s * 0.2), Offset(s * 0.5, s * 0.09), stem);
    canvas.drawCircle(Offset(s * 0.5, s * 0.075), s * 0.085, Paint()..color = const Color(0x33FFC857));
    canvas.drawCircle(Offset(s * 0.5, s * 0.075), s * 0.05, Paint()..color = const Color(0xFFFFC857));

    final ear = Paint()..color = c[1];
    canvas.drawCircle(Offset(s * 0.17, s * 0.4), s * 0.075, ear);
    canvas.drawCircle(Offset(s * 0.83, s * 0.4), s * 0.075, ear);
    canvas.drawOval(Rect.fromCenter(center: Offset(s * 0.36, s * 0.88), width: s * 0.2, height: s * 0.1), ear);
    canvas.drawOval(Rect.fromCenter(center: Offset(s * 0.64, s * 0.88), width: s * 0.2, height: s * 0.1), ear);

    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.14, s * 0.18, s * 0.72, s * 0.7),
      Radius.circular(s * 0.3),
    );
    canvas.drawRRect(
      body,
      Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: c).createShader(body.outerRect),
    );
    canvas.drawOval(Rect.fromCenter(center: Offset(s * 0.5, s * 0.78), width: s * 0.4, height: s * 0.18), Paint()..color = const Color(0x26FFFFFF));
    canvas.drawOval(Rect.fromLTWH(s * 0.24, s * 0.24, s * 0.16, s * 0.08), Paint()..color = const Color(0x40FFFFFF));

    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.035
      ..strokeCap = StrokeCap.round;
    final eyeL = Offset(s * 0.36, s * 0.5);
    final eyeR = Offset(s * 0.64, s * 0.5);
    final blink = t > 0.94 || (t > 0.46 && t < 0.49);

    if (mood == 'happy' || blink) {
      for (final e in [eyeL, eyeR]) {
        if (mood == 'happy') {
          canvas.drawArc(Rect.fromCenter(center: e, width: s * 0.15, height: s * 0.15), pi, pi, false, line);
        } else {
          canvas.drawLine(e.translate(-s * 0.06, 0), e.translate(s * 0.06, 0), line);
        }
      }
    } else {
      for (final e in [eyeL, eyeR]) {
        canvas.drawCircle(e, s * 0.085, Paint()..color = Colors.white);
        final dx = mood == 'angry' ? 0.0 : sin(t * 2 * pi) * s * 0.01;
        canvas.drawCircle(e.translate(dx, s * 0.008), s * (mood == 'angry' ? 0.04 : 0.05), Paint()..color = ink);
        canvas.drawCircle(e.translate(dx - s * 0.015, -s * 0.012), s * 0.014, Paint()..color = Colors.white);
      }
    }

    if (mood == 'angry') {
      canvas.drawLine(Offset(s * 0.26, s * 0.37), Offset(s * 0.43, s * 0.43), line);
      canvas.drawLine(Offset(s * 0.74, s * 0.37), Offset(s * 0.57, s * 0.43), line);
    } else if (mood == 'worried') {
      canvas.drawLine(Offset(s * 0.27, s * 0.42), Offset(s * 0.43, s * 0.37), line);
      canvas.drawLine(Offset(s * 0.73, s * 0.42), Offset(s * 0.57, s * 0.37), line);
      canvas.drawOval(Rect.fromCenter(center: Offset(s * 0.8, s * 0.28), width: s * 0.05, height: s * 0.08), Paint()..color = const Color(0xFF60A5FA));
    }

    final blush = Paint()..color = mood == 'angry' ? const Color(0x55DC2626) : const Color(0x66FF8FB1);
    canvas.drawCircle(Offset(s * 0.25, s * 0.62), s * 0.05, blush);
    canvas.drawCircle(Offset(s * 0.75, s * 0.62), s * 0.05, blush);

    switch (mood) {
      case 'happy':
        canvas.drawArc(
          Rect.fromCenter(center: Offset(s * 0.5, s * 0.62), width: s * 0.26, height: s * 0.22),
          0,
          pi,
          true,
          Paint()..color = const Color(0xFF7F1D1D),
        );
        break;
      case 'angry':
        canvas.drawArc(Rect.fromCenter(center: Offset(s * 0.5, s * 0.71), width: s * 0.2, height: s * 0.12), pi, pi, false, line);
        break;
      case 'worried':
        canvas.drawOval(Rect.fromCenter(center: Offset(s * 0.5, s * 0.68), width: s * 0.07, height: s * 0.09), Paint()..color = ink);
        break;
      default:
        canvas.drawArc(Rect.fromCenter(center: Offset(s * 0.5, s * 0.64), width: s * 0.18, height: s * 0.1), 0, pi, false, line);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(MascotPainter old) => true;
}

// ======================= الاحتفال (قبعات + ورد + كونفيتي) =======================
void celebrate(BuildContext context, [String? msg]) {
  HapticFeedback.mediumImpact();
  SystemSound.play(SystemSoundType.click);
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;
  final text = msg ?? L.t('cheer${1 + Random().nextInt(4)}');
  late OverlayEntry entry;
  entry = OverlayEntry(builder: (_) => CelebrationLayer(message: text, onDone: () => entry.remove()));
  overlay.insert(entry);
}

class CelebrationLayer extends StatefulWidget {
  final String message;
  final VoidCallback onDone;
  const CelebrationLayer({super.key, required this.message, required this.onDone});

  @override
  State<CelebrationLayer> createState() => _CelebrationLayerState();
}

class _CelebrationLayerState extends State<CelebrationLayer> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  final _rnd = Random();
  late final List<List<double>> _ps;
  static const _emojis = ['🌸', '🎉', '✨', '🌼', '🎊', '💜', '🌷'];

  @override
  void initState() {
    super.initState();
    _ps = List.generate(
      26,
      (_) => [_rnd.nextDouble(), _rnd.nextDouble() * 0.35, _rnd.nextDouble() * 6, 18 + _rnd.nextDouble() * 16, _rnd.nextInt(_emojis.length).toDouble()],
    );
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3000));
    _c.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return IgnorePointer(
      child: Material(
        type: MaterialType.transparency,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            final kids = <Widget>[];
            for (final p in _ps) {
              final u = ((t - p[1]) / 0.65).clamp(0.0, 1.0);
              if (u <= 0 || u >= 1) continue;
              final x = p[0] * (size.width - 30) + sin(u * 7 + p[2]) * 22;
              final y = -40 + u * (size.height + 60);
              kids.add(Positioned(
                left: x,
                top: y,
                child: Transform.rotate(angle: u * 6 + p[2], child: Text(_emojis[p[4].toInt()], style: TextStyle(fontSize: p[3]))),
              ));
            }
            for (var i = 0; i < 5; i++) {
              final u = ((t - i * 0.05) / 0.6).clamp(0.0, 1.0);
              if (u <= 0 || u >= 1) continue;
              final x = size.width * (0.1 + 0.18 * i);
              final y = size.height * 0.78 - 4 * u * (1 - u) * size.height * 0.55;
              kids.add(Positioned(
                left: x,
                top: y,
                child: Transform.rotate(angle: u * 5 * pi * (i.isEven ? 1 : -1), child: const Text('🎓', style: TextStyle(fontSize: 42))),
              ));
            }
            final o = (t < 0.1 ? t / 0.1 : (t > 0.72 ? (1 - t) / 0.28 : 1.0)).clamp(0.0, 1.0);
            kids.add(Center(
              child: Opacity(
                opacity: o,
                child: Transform.scale(
                  scale: 0.8 + 0.2 * o,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Mascot(mood: 'happy', size: 130),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                        decoration: BoxDecoration(color: const Color(0xB3000000), borderRadius: BorderRadius.circular(22)),
                        child: Text(widget.message, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                ),
              ),
            ));
            return Stack(fit: StackFit.expand, children: kids);
          },
        ),
      ),
    );
  }
}

// ======================= عناصر مشتركة =======================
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
        ..color = const Color(0x33FFFFFF)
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
          colors: [Color(0xFFFFFFFF), Color(0xFFFFC857)],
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFFFF8A00), Color(0xFFE52E71)]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🔥', style: TextStyle(fontSize: 16)),
          const SizedBox(width: 5),
          Text('$days', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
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
                  Text('${values[i]}', style: TextStyle(fontSize: 12, color: P.muted)),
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
                    L.weekday(days[i].weekday),
                    style: TextStyle(
                      fontSize: 9.5,
                      color: dayDiff(days[i], now) == 0 ? P.gold : P.muted,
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

// ======================= أفعال مشتركة =======================
void markPrayer(BuildContext context, AppState s, int i, bool done) {
  s.setPrayer(i, done);
  if (done) {
    HapticFeedback.lightImpact();
    if (s.todayCount == 5) celebrate(context, L.t('cheer_prayers'));
  }
}

void toggleTaskUi(BuildContext context, AppState s, Task t) {
  final wasDone = t.done;
  s.toggleTask(t.id);
  if (!wasDone) celebrate(context);
}

Future<void> askPrayerDialog(BuildContext context, AppState s, int i, void Function(String mood) onMood) {
  final name = AppState.prayerNames[i];
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      backgroundColor: P.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      icon: Icon(AppState.prayerIcons[i], color: P.gold, size: 38),
      title: Text(L.t('alert_title', [name]), textAlign: TextAlign.center),
      content: Text(L.t('did_pray', [name]), textAlign: TextAlign.center, style: TextStyle(color: P.muted, fontSize: 16)),
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowButtonSpacing: 8,
      actions: [
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF059669), foregroundColor: Colors.white),
          onPressed: () {
            Navigator.pop(ctx);
            markPrayer(context, s, i, true);
            onMood('happy');
          },
          icon: const Icon(Icons.check_circle_rounded),
          label: Text(L.t('yes_prayed')),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626), foregroundColor: Colors.white),
          onPressed: () {
            Navigator.pop(ctx);
            onMood('angry');
          },
          icon: const Icon(Icons.cancel_rounded),
          label: Text(L.t('not_yet')),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(L.t('later'), style: TextStyle(color: P.muted)),
        ),
      ],
    ),
  );
}

// ======================= التطبيق =======================
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  await state.load();
  runApp(DisciplineApp(state: state));
}

ThemeData themeFor(bool dark) {
  final base = dark ? ThemeData.dark(useMaterial3: true) : ThemeData.light(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: P.bg,
    colorScheme: base.colorScheme.copyWith(primary: P.accent, secondary: P.gold, surface: P.surface),
    appBarTheme: AppBarTheme(
      backgroundColor: P.bg,
      foregroundColor: P.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
    ),
  );
}

class DisciplineApp extends StatelessWidget {
  final AppState state;
  const DisciplineApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final sys = WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
        final dark = state.themeMode == 'dark' || (state.themeMode == 'system' && sys);
        P.apply(dark);
        return MaterialApp(
          title: L.t('app'),
          debugShowCheckedModeBanner: false,
          theme: themeFor(dark),
          builder: (context, child) => Directionality(
            textDirection: L.rtl ? TextDirection.rtl : TextDirection.ltr,
            child: child!,
          ),
          home: Shell(state: state),
        );
      },
    );
  }
}

void openTaskEditor(BuildContext context, AppState s, [Task? t]) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TaskEditorPage(state: s, task: t)));
}

void openFocus(BuildContext context, AppState s, [Task? t]) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => FocusPage(state: s, task: t)));
}

// ======================= الهيكل + القائمة الجانبية =======================
class Shell extends StatefulWidget {
  final AppState state;
  const Shell({super.key, required this.state});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  Timer? _timer;
  bool _dialog = false;
  AppState get s => widget.state;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => _checkPrayer());
    WidgetsBinding.instance.addPostFrameCallback((_) => _welcome());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _goChat(String mood) {
    s.setMood(mood, announce: true);
    s.setTab(4);
  }

  void _checkPrayer() {
    if (!mounted || _dialog || !s.showPrayers) return;
    final now = DateTime.now();
    final hmNow = '${two(now.hour)}:${two(now.minute)}';
    for (var i = 0; i < 5; i++) {
      final k = '${AppState.keyOf(now)}-$i';
      if (s.prayerTimes[i] == hmNow && !s.alerted.contains(k) && !s.isDone(i)) {
        s.alerted.add(k);
        _dialog = true;
        askPrayerDialog(context, s, i, _goChat).whenComplete(() {
          _dialog = false;
        });
        break;
      }
    }
  }

  Future<void> _welcome() async {
    if (!mounted || s.onboarded) return;
    var lang = s.lang;
    var gender = s.gender;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          backgroundColor: P.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Column(
            children: [
              const Mascot(mood: 'happy', size: 90),
              const SizedBox(height: 8),
              Text(L.t('welcome'), textAlign: TextAlign.center),
              Text(L.t('welcome_sub'), textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: P.muted)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(L.t('language'), style: TextStyle(color: P.muted)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (final e in kLangs.entries)
                    ChoiceChip(
                      label: Text(e.value),
                      selected: lang == e.key,
                      onSelected: (_) => setD(() {
                        lang = e.key;
                        L.lang = e.key;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(L.t('gender'), style: TextStyle(color: P.muted)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(L.t('g_f')),
                    selected: gender == 'f',
                    onSelected: (_) => setD(() {
                      gender = 'f';
                      L.gender = 'f';
                    }),
                  ),
                  ChoiceChip(
                    label: Text(L.t('g_m')),
                    selected: gender == 'm',
                    onSelected: (_) => setD(() {
                      gender = 'm';
                      L.gender = 'm';
                    }),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () {
                s.setProfile(lang, gender);
                Navigator.pop(ctx);
              },
              child: Text(L.t('lets_go')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawer(List<List<Object>> items, int tab) {
    return Drawer(
      backgroundColor: P.surface,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(16),
              decoration: cardDeco(gradient: [P.heroA, P.heroB], radius: 24),
              child: Row(
                children: [
                  Mascot(mood: s.mood, size: 64),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(L.t('bot_name'), style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                        Text(L.t('app'), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                      ],
                    ),
                  ),
                  StreakBadge(days: s.streak),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final it in items)
                    ListTile(
                      leading: Icon(it[0] as IconData, color: tab == it[2] ? P.accent : P.muted),
                      title: Text(
                        L.t(it[1] as String),
                        style: TextStyle(fontWeight: tab == it[2] ? FontWeight.w800 : FontWeight.w500, color: P.text),
                      ),
                      selected: tab == it[2],
                      onTap: () {
                        s.setTab(it[2] as int);
                        Navigator.of(context).pop();
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final tab = (s.tab == 2 && !s.showPrayers) ? 0 : s.tab;
        final items = <List<Object>>[
          [Icons.home_rounded, 'home', 0],
          [Icons.task_alt_rounded, 'tasks', 1],
          if (s.showPrayers) [Icons.alarm_rounded, 'prayers', 2],
          [Icons.insights_rounded, 'progress', 3],
          [Icons.chat_bubble_rounded, 'chat', 4],
          [Icons.lightbulb_rounded, 'tips', 5],
          [Icons.settings_rounded, 'settings', 6],
        ];
        const titleKeys = ['home', 'tasks', 'prayers', 'progress', 'chat', 'tips', 'settings'];
        return Scaffold(
          appBar: AppBar(
            title: Text(L.t(titleKeys[tab]), style: const TextStyle(fontWeight: FontWeight.w800)),
            actions: [
              IconButton(
                icon: Icon(P.dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
                onPressed: () => s.setThemeMode(P.dark ? 'light' : 'dark'),
              ),
            ],
          ),
          drawer: _drawer(items, tab),
          body: IndexedStack(
            index: tab,
            children: [
              HomeScreen(state: s),
              TasksScreen(state: s),
              PrayerScreen(state: s, onMood: _goChat),
              StatsScreen(state: s),
              ChatScreen(state: s),
              TipsScreen(state: s),
              SettingsScreen(state: s),
            ],
          ),
        );
      },
    );
  }
}

// ======================= الرئيسية =======================
class HomeScreen extends StatefulWidget {
  final AppState state;
  const HomeScreen({super.key, required this.state});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tip = Random().nextInt(100);
  AppState get s => widget.state;

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return L.t('g_morning');
    if (h < 17) return L.t('g_noon');
    return L.t('g_eve');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final top = s.todayTasks.take(3).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_greeting, style: TextStyle(color: P.muted, fontSize: 14)),
                      const SizedBox(height: 4),
                      Text(L.t('home_title'), style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                StreakBadge(days: s.streak),
              ],
            ),
            const SizedBox(height: 16),
            _mascotCard(),
            const SizedBox(height: 16),
            _hero(),
            if (s.showPrayers) ...[const SizedBox(height: 18), _prayerRow(context)],
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(child: Text(L.t('focus_today'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
                TextButton(onPressed: () => s.setTab(1), child: Text(L.t('view_all'))),
              ],
            ),
            _taskProgress(),
            if (top.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(child: Text(L.t('no_left'), style: TextStyle(color: P.faint))),
              ),
            for (final t in top)
              TaskTile(
                key: ValueKey('home_${t.id}'),
                task: t,
                onTap: () => openTaskEditor(context, s, t),
                onToggle: () => toggleTaskUi(context, s, t),
              ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _action(Icons.add_rounded, L.t('new_task'), P.accent, () => openTaskEditor(context, s))),
                const SizedBox(width: 12),
                Expanded(child: _action(Icons.timer_rounded, L.t('focus_btn'), P.gold, () => openFocus(context, s))),
              ],
            ),
            const SizedBox(height: 18),
            _tipCard(),
          ],
        );
      },
    );
  }

  Widget _mascotCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDeco(),
      child: Row(
        children: [
          Mascot(mood: s.mood, size: 84),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  L.t('ml_${s.mood}'),
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: P.text, height: 1.4),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => s.setTab(4),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                  label: Text(L.t('talk_btn')),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero() {
    final pr = s.showPrayers;
    final done = s.todayCount;
    final tot = s.doneToday + s.todayTasks.length;
    final progress = pr ? done / 5 : (tot == 0 ? 0.0 : s.doneToday / tot);
    final label = pr ? '$done/5' : '${s.doneToday}/$tot';
    String title;
    String sub;
    if (pr) {
      title = done == 0 ? L.t('hero_0') : (done == 5 ? L.t('hero_5') : L.t('hero_n', [5 - done]));
      sub = done == 5 ? L.t('hero_sub5') : L.t('hero_sub');
    } else {
      title = s.doneToday == 0
          ? L.t('ht_0')
          : (s.todayTasks.isEmpty ? L.t('ht_all') : L.t('ht_n', [s.todayTasks.length]));
      sub = L.t('ht_sub');
    }
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: cardDeco(gradient: [P.heroA, P.heroB], radius: 28),
      child: Row(
        children: [
          SizedBox(
            width: 104,
            height: 104,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => CustomPaint(
                painter: RingPainter(v),
                child: Center(child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800))),
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, height: 1.3)),
                const SizedBox(height: 8),
                Text(sub, style: const TextStyle(color: Colors.white70, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _prayerRow(BuildContext context) {
    return Row(
      children: List.generate(5, (i) {
        final on = s.isDone(i);
        return Expanded(
          child: GestureDetector(
            onTap: () => markPrayer(context, s, i, !s.isDone(i)),
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: on ? const LinearGradient(colors: [P.green, Color(0xFF059669)]) : null,
                    color: on ? null : P.card,
                    border: Border.all(color: on ? Colors.transparent : P.line),
                  ),
                  child: Icon(on ? Icons.check_rounded : AppState.prayerIcons[i], color: on ? Colors.white : P.muted),
                ),
                const SizedBox(height: 6),
                Text(AppState.prayerNames[i], style: TextStyle(fontSize: 12, color: on ? P.green : P.muted)),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _taskProgress() {
    final total = s.doneToday + s.todayTasks.length;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDeco(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(L.t('done_of', [s.doneToday, total]), style: const TextStyle(fontWeight: FontWeight.w600))),
              Text('${(s.todayTaskProgress * 100).round()}%', style: TextStyle(color: P.gold, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(value: s.todayTaskProgress, minHeight: 8, backgroundColor: P.line, color: P.gold),
          ),
        ],
      ),
    );
  }

  Widget _action(IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.5)),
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

  Widget _tipCard() {
    final tips = L.tips();
    final tip = tips[_tip % tips.length];
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 8, 8),
      decoration: cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_rounded, color: P.gold, size: 20),
              const SizedBox(width: 8),
              Text(L.t('tip_title'), style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: Padding(
              key: ValueKey(_tip),
              padding: const EdgeInsetsDirectional.only(end: 10),
              child: Text(tip, style: TextStyle(fontSize: 16, height: 1.55, color: P.text)),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: IconButton(
              icon: Icon(Icons.autorenew_rounded, color: P.gold),
              onPressed: () => setState(() => _tip++),
            ),
          ),
        ],
      ),
    );
  }
}

// ======================= المهام =======================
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
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: P.line)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Material(
          color: P.card,
          child: InkWell(
            onTap: onTap,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 5, color: t.done ? P.line : prioColor(t.priority)),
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
                            color: t.done ? P.green : Colors.transparent,
                            border: Border.all(color: t.done ? P.green : P.faint, width: 2),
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
                              color: t.done ? P.faint : P.text,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            children: [
                              _meta(catIcon(t.category), L.t('c_${t.category}'), P.muted),
                              if (t.due != null) _meta(Icons.event_rounded, dueLabel(t.due!), overdue ? P.red : P.gold),
                              if (t.subs.isNotEmpty) _meta(Icons.checklist_rtl_rounded, '${t.subsDone}/${t.subs.length}', P.muted),
                              if (t.daily) _meta(Icons.repeat_rounded, L.t('daily_tag'), P.teal),
                              if (t.focusMin > 0) _meta(Icons.timer_rounded, L.t('min_short', [t.focusMin]), P.accent),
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
  AppState get s => widget.state;

  List<Task> _list() {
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
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.white70)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final list = _list();
        final filters = [L.t('f_today'), L.t('f_up'), L.t('f_done'), L.t('f_all')];
        return Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: P.accent,
            foregroundColor: Colors.white,
            onPressed: () => openTaskEditor(context, s),
            icon: const Icon(Icons.add_rounded),
            label: Text(L.t('new_task')),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 90),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: cardDeco(gradient: [P.heroA, P.heroB]),
                child: Column(
                  children: [
                    Row(
                      children: [
                        _stat('${s.doneToday}', L.t('done_today'), P.green),
                        _stat('${s.todayTasks.length}', L.t('remaining'), Colors.white),
                        _stat('${s.overdueCount}', L.t('overdue'), s.overdueCount > 0 ? const Color(0xFFFCA5A5) : Colors.white54),
                        _stat('${s.focusToday}', L.t('focus'), const Color(0xFFFFC857)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: s.todayTaskProgress,
                        minHeight: 8,
                        backgroundColor: Colors.white24,
                        color: const Color(0xFFFFC857),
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
                  itemCount: filters.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => ChoiceChip(
                    label: Text(filters[i]),
                    selected: _filter == i,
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
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(L.t('all_cats')),
                        selected: _cat == null,
                        onSelected: (_) => setState(() => _cat = null),
                      ),
                    ),
                    for (final c in catsFor(s))
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          avatar: Icon(catIcon(c), size: 16),
                          label: Text(L.t('c_$c')),
                          selected: _cat == c,
                          onSelected: (_) => setState(() => _cat = _cat == c ? null : c),
                        ),
                      ),
                  ],
                ),
              ),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 50),
                  child: Column(
                    children: [
                      Icon(Icons.inbox_rounded, size: 52, color: P.faint),
                      const SizedBox(height: 10),
                      Text(L.t('no_tasks'), style: TextStyle(color: P.faint)),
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
                    decoration: BoxDecoration(color: P.red.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(18)),
                    child: const Icon(Icons.delete_outline_rounded, color: P.red),
                  ),
                  onDismissed: (_) {
                    final removed = s.removeTask(t.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(L.t('deleted')),
                        action: removed == null ? null : SnackBarAction(label: L.t('undo'), onPressed: () => s.restoreTask(removed)),
                      ),
                    );
                  },
                  child: TaskTile(
                    task: t,
                    onTap: () => openTaskEditor(context, s, t),
                    onToggle: () => toggleTaskUi(context, s, t),
                  ),
                ),
            ],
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
    _cat = t?.category ?? 'personal';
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
      _snack(L.t('need_title'));
      return;
    }
    if (_subCtrl.text.trim().isNotEmpty) _subs.add(SubTask(_subCtrl.text.trim()));
    final old = widget.task;
    widget.state.upsertTask(Task(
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
    ));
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
      _snack(L.t('need_title'));
      return;
    }
    if (widget.state.apiKey.trim().isEmpty) {
      _snack(L.t('need_key'));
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
      if (mounted) _snack(L.t('e_unexp'));
    }
    if (mounted) setState(() => _aiBusy = false);
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: P.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(L.t('del_q')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(L.t('cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(L.t('delete'), style: const TextStyle(color: P.red))),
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
        child: Text(t, style: TextStyle(fontWeight: FontWeight.w700, color: P.muted)),
      );

  InputDecoration _input(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: P.faint),
        filled: true,
        fillColor: P.card,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      );

  @override
  Widget build(BuildContext context) {
    final editing = widget.task != null;
    final today = DateTime.now();
    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? L.t('edit_task') : L.t('new_task')),
        actions: [
          if (editing) IconButton(icon: const Icon(Icons.delete_outline_rounded, color: P.red), onPressed: _delete),
          TextButton(onPressed: _save, child: Text(L.t('save'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          _label(L.t('title')),
          TextField(controller: _title, decoration: _input(L.t('title_hint'))),
          _label(L.t('notes')),
          TextField(controller: _note, minLines: 2, maxLines: 5, decoration: _input(L.t('notes_hint'))),
          _label(L.t('category')),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final c in catsFor(widget.state))
                ChoiceChip(
                  avatar: Icon(catIcon(c), size: 16),
                  label: Text(L.t('c_$c')),
                  selected: _cat == c,
                  onSelected: (_) => setState(() => _cat = c),
                ),
            ],
          ),
          _label(L.t('priority')),
          Wrap(
            spacing: 8,
            children: [
              for (final p in [2, 1, 0])
                ChoiceChip(label: Text(prioName(p)), selected: _prio == p, onSelected: (_) => setState(() => _prio = p)),
            ],
          ),
          _label(L.t('due')),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              ChoiceChip(label: Text(L.t('no_due')), selected: _due == null, onSelected: (_) => setState(() => _due = null)),
              ChoiceChip(
                label: Text(L.t('d_today')),
                selected: _due != null && dayDiff(_due!, today) == 0,
                onSelected: (_) => setState(() => _due = DateTime(today.year, today.month, today.day)),
              ),
              ChoiceChip(
                label: Text(L.t('d_tom')),
                selected: _due != null && dayDiff(_due!, today) == 1,
                onSelected: (_) => setState(() => _due = DateTime(today.year, today.month, today.day + 1)),
              ),
              ActionChip(
                avatar: const Icon(Icons.event_rounded, size: 16),
                label: Text(_due != null && dayDiff(_due!, today) > 1 ? dueLabel(_due!) : L.t('pick_date')),
                onPressed: _pickDate,
              ),
            ],
          ),
          const SizedBox(height: 10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(L.t('daily')),
            value: _daily,
            onChanged: (v) => setState(() => _daily = v),
          ),
          _label(L.t('steps')),
          for (var i = 0; i < _subs.length; i++)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              decoration: cardDeco(radius: 14),
              child: Row(
                children: [
                  Checkbox(value: _subs[i].done, onChanged: (v) => setState(() => _subs[i].done = v ?? false)),
                  Expanded(child: Text(_subs[i].title, style: TextStyle(decoration: _subs[i].done ? TextDecoration.lineThrough : null))),
                  IconButton(
                    icon: Icon(Icons.close_rounded, size: 18, color: P.faint),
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
                  decoration: _input(L.t('add_step')),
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
                : Icon(Icons.auto_awesome, color: P.gold),
            label: Text(_aiBusy ? L.t('thinking') : L.t('ai_break')),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          ),
          if (editing) ...[
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: () => openFocus(context, widget.state, widget.task),
              icon: const Icon(Icons.timer_rounded),
              label: Text(L.t('focus_on_task')),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            ),
          ],
        ],
      ),
    );
  }
}

// ======================= مؤقت التركيز =======================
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
    celebrate(context, L.t('well_done'));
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
      appBar: AppBar(title: Text(L.t('focus_page'))),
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
                  child: Text(
                    L.t('task_is', [widget.task!.title]),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              const Spacer(),
              Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [P.heroA, P.heroB])),
                child: CustomPaint(
                  painter: RingPainter(progress.clamp(0.0, 1.0)),
                  child: Center(
                    child: Text('$mm:$ss', style: const TextStyle(color: Colors.white, fontSize: 52, fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
              const SizedBox(height: 26),
              Wrap(
                spacing: 8,
                children: [
                  for (final m in [15, 25, 45, 60])
                    ChoiceChip(
                      label: Text(L.t('min_short', [m])),
                      selected: _minutes == m,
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
                      label: Text(L.t('stop_save')),
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54), backgroundColor: const Color(0xFFDC2626), foregroundColor: Colors.white),
                    )
                  : FilledButton.icon(
                      onPressed: _start,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(L.t('start')),
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                    ),
              const SizedBox(height: 8),
              Text(L.t('keep_open'), style: TextStyle(color: P.faint, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================= الصلوات =======================
class PrayerScreen extends StatefulWidget {
  final AppState state;
  final void Function(String mood) onMood;
  const PrayerScreen({super.key, required this.state, required this.onMood});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  late final TextEditingController _city = TextEditingController(text: widget.state.city);
  late final TextEditingController _country = TextEditingController(text: widget.state.country);
  bool _busy = false;
  AppState get s => widget.state;

  @override
  void dispose() {
    _city.dispose();
    _country.dispose();
    super.dispose();
  }

  int? _nextIndex() {
    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute;
    for (var i = 0; i < 5; i++) {
      final p = s.prayerTimes[i].split(':');
      if (int.parse(p[0]) * 60 + int.parse(p[1]) > nowMin) return i;
    }
    return null;
  }

  String _remaining(int i) {
    final now = DateTime.now();
    final p = s.prayerTimes[i].split(':');
    final diff = int.parse(p[0]) * 60 + int.parse(p[1]) - (now.hour * 60 + now.minute);
    final h = diff ~/ 60;
    final m = diff % 60;
    if (h == 0) return L.t('after_m', [m]);
    return L.t('after_hm', [h, m]);
  }

  Future<void> _pickTime(int i) async {
    final p = s.prayerTimes[i].split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1])),
    );
    if (t != null) s.setTime(i, '${two(t.hour)}:${two(t.minute)}');
  }

  Future<void> _fetch() async {
    setState(() => _busy = true);
    s.setCityCountry(_city.text.trim(), _country.text.trim());
    final ok = await s.fetchPrayerTimes();
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L.t(ok ? 'fetched' : 'fetch_fail'))));
  }

  InputDecoration _input(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: P.faint),
        filled: true,
        fillColor: P.card,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final next = _nextIndex();
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Text(L.t('prayer_hint'), style: TextStyle(color: P.muted, height: 1.5)),
            const SizedBox(height: 14),
            if (next != null)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: cardDeco(gradient: [P.heroA, P.heroB]),
                child: Row(
                  children: [
                    Icon(AppState.prayerIcons[next], size: 34, color: const Color(0xFFFFC857)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(L.t('next_prayer'), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                          Text(
                            '${AppState.prayerNames[next]}  •  ${_remaining(next)}',
                            style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            for (var i = 0; i < 5; i++) _tile(i, next == i),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: TextField(controller: _city, decoration: _input(L.t('city')))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: _country, decoration: _input(L.t('country')))),
              ],
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _busy ? null : _fetch,
              icon: _busy
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.sync_rounded),
              label: Text(L.t('fetch')),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            ),
          ],
        );
      },
    );
  }

  Widget _tile(int i, bool isNext) {
    final on = s.isDone(i);
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: P.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: isNext ? P.gold : P.line, width: isNext ? 1.5 : 1),
      ),
      child: Row(
        children: [
          Icon(AppState.prayerIcons[i], color: on ? P.green : P.muted),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppState.prayerNames[i], style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                GestureDetector(
                  onTap: () => _pickTime(i),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(s.prayerTimes[i], style: TextStyle(color: P.gold, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 4),
                      Icon(Icons.edit_rounded, size: 13, color: P.faint),
                    ],
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: L.t('test_alert'),
            icon: Icon(Icons.notifications_active_outlined, color: P.muted),
            onPressed: () => askPrayerDialog(context, s, i, widget.onMood),
          ),
          Switch(value: on, onChanged: (v) => markPrayer(context, s, i, v)),
        ],
      ),
    );
  }
}

// ======================= التقدم =======================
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
            Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: P.muted)),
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
    if (state.showPrayers) {
      final total = state.weekPrayers;
      if (total >= 30) return L.t('ip1');
      if (total >= 20) return L.t('ip2');
      if (total >= 10) return L.t('ip3');
      return L.t('ip4');
    }
    final total = state.weekTasks;
    if (total >= 20) return L.t('it1');
    if (total >= 10) return L.t('it2');
    if (total >= 4) return L.t('it3');
    return L.t('it4');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final week = state.lastWeek;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Row(
              children: [
                _stat('🔥', '${state.streak}', L.t('streak_d')),
                const SizedBox(width: 10),
                _stat('✅', '${state.weekTasks}', L.t('wk_tasks')),
                const SizedBox(width: 10),
                _stat('⏱️', '${state.weekFocus}', L.t('wk_focus')),
              ],
            ),
            if (state.showPrayers)
              _section(
                L.t('c_prayers'),
                WeekBars(days: week, values: week.map(state.countFor).toList(), maxValue: 5, colors: [P.heroA, P.green]),
              ),
            _section(
              L.t('c_tasks'),
              WeekBars(
                days: week,
                values: week.map(state.tasksOn).toList(),
                maxValue: week.map(state.tasksOn).fold(0, max),
                colors: [P.heroA, P.gold],
              ),
            ),
            _section(
              L.t('c_focus'),
              WeekBars(
                days: week,
                values: week.map(state.focusOn).toList(),
                maxValue: week.map(state.focusOn).fold(0, max),
                colors: [P.heroA, P.accent],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: cardDeco(),
              child: Text(_insight(), style: TextStyle(fontSize: 15, height: 1.6, color: P.muted)),
            ),
          ],
        );
      },
    );
  }
}

// ======================= النصائح =======================
class TipsScreen extends StatelessWidget {
  final AppState state;
  const TipsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final tips = L.tips();
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          itemCount: tips.length,
          itemBuilder: (_, i) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(16),
            decoration: cardDeco(radius: 18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: P.gold.withValues(alpha: 0.2), shape: BoxShape.circle),
                  child: Text('${i + 1}', style: TextStyle(color: P.gold, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(tips[i], style: TextStyle(fontSize: 15.5, height: 1.55, color: P.text))),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ======================= المحادثة =======================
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
      final txt = (m.sender == 'user' && m.ms > 0) ? '[${hm(m.ms)}] ${m.text}' : m.text;
      if (out.isNotEmpty && out.last['role'] == role) {
        final parts = out.last['parts'] as List<dynamic>;
        final first = parts.first as Map<String, dynamic>;
        first['text'] = '${first['text']}\n$txt';
      } else {
        out.add(<String, dynamic>{
          'role': role,
          'parts': <dynamic>[
            <String, dynamic>{'text': txt}
          ],
        });
      }
    }
    while (out.isNotEmpty && out.first['role'] != 'user') {
      out.removeAt(0);
    }
    return out;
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
        final low = text.toLowerCase();
        final tired = text.contains('تعب') || low.contains('tired') || text.contains('थक');
        final motiv = text.contains('حفز') || text.contains('تحفيز') || low.contains('motiv') || text.contains('प्रेरण');
        s.setMood(tired ? 'worried' : (motiv ? 'happy' : 'angry'));
        s.addMessage(ChatMsg('ai', L.t(tired ? 'off_tired' : (motiv ? 'off_motiv' : 'off_other'))));
      } else {
        var reply = await AiService.generate(apiKey: s.apiKey, system: s.aiSystemPrompt(), contents: _history());
        final m = RegExp(r'\[MOOD:(calm|happy|angry|worried)\]', caseSensitive: false).firstMatch(reply);
        if (m != null) s.setMood(m.group(1)!.toLowerCase());
        reply = reply.replaceAll(RegExp(r'\[MOOD:[a-zA-Z]+\]'), '').trim();
        if (reply.isEmpty) throw AiException(L.t('e_empty'));
        s.addMessage(ChatMsg('ai', reply));
      }
    } on AiException catch (e) {
      s.addMessage(ChatMsg('err', e.message));
    } catch (_) {
      s.addMessage(ChatMsg('err', L.t('e_unexp')));
    }
    if (mounted) setState(() => _loading = false);
    _scrollDown();
  }

  Color get _moodColor {
    switch (s.mood) {
      case 'angry':
        return const Color(0xFFEF4444);
      case 'happy':
        return P.green;
      case 'worried':
        return const Color(0xFFF59E0B);
      default:
        return P.accent;
    }
  }

  String _dayLabel(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    final diff = dayDiff(d, DateTime.now());
    if (diff == 0) return L.t('d_today');
    if (diff == -1) return L.t('d_yest');
    return '${d.day}/${d.month}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final quick = [
      [L.t('q1'), L.t('q1t')],
      [L.t('q2'), L.t('q2t')],
      [L.t('q3'), L.t('q3t')],
      [L.t('q4'), L.t('q4t')],
    ];
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final msgs = s.messages;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 8, 8),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 500),
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: _moodColor, width: 3),
                      color: P.card,
                    ),
                    child: ClipOval(child: SizedBox(width: 62, height: 62, child: FittedBox(child: Mascot(mood: s.mood, size: 80)))),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(L.t('bot_name'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                        Text(L.t('status', [L.t('m_${s.mood}')]), style: TextStyle(color: _moodColor, fontSize: 12.5, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.tune_rounded), onPressed: () => s.setTab(6)),
                ],
              ),
            ),
            if (s.apiKey.trim().isEmpty)
              GestureDetector(
                onTap: () => s.setTab(6),
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: P.gold.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)),
                  child: Text(L.t('no_key'), style: TextStyle(color: P.gold, fontSize: 12)),
                ),
              ),
            Divider(height: 1, color: P.line),
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.all(16),
                itemCount: msgs.length + (_loading ? 1 : 0),
                itemBuilder: (context, i) {
                  if (i == msgs.length) return const Bubble(kind: 'ai', child: TypingDots());
                  final m = msgs[i];
                  final newDay = m.ms > 0 && (i == 0 || msgs[i - 1].ms == 0 || dayDiff(DateTime.fromMillisecondsSinceEpoch(m.ms), DateTime.fromMillisecondsSinceEpoch(msgs[i - 1].ms)) != 0);
                  return Column(
                    children: [
                      if (newDay)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(_dayLabel(m.ms), style: TextStyle(color: P.faint, fontSize: 12)),
                        ),
                      Bubble(
                        kind: m.sender,
                        time: m.ms > 0 ? hm(m.ms) : null,
                        child: Text(
                          m.text,
                          style: TextStyle(fontSize: 15, height: 1.5, color: m.sender == 'user' ? Colors.white : P.text),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: quick.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => ActionChip(label: Text(quick[i][0]), onPressed: () => _send(quick[i][1])),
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
                        hintText: L.t('type_hint'),
                        hintStyle: TextStyle(color: P.faint),
                        filled: true,
                        fillColor: P.card,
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
                      decoration: BoxDecoration(shape: BoxShape.circle, color: P.accent),
                      child: const Icon(Icons.send_rounded, size: 22, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class Bubble extends StatelessWidget {
  final String kind; // user | ai | err
  final Widget child;
  final String? time;
  const Bubble({super.key, required this.kind, required this.child, this.time});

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
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          decoration: BoxDecoration(
            color: isUser ? P.accent : (isErr ? P.red.withValues(alpha: 0.15) : P.card),
            border: isUser ? null : Border.all(color: isErr ? P.red.withValues(alpha: 0.5) : P.line),
            borderRadius: BorderRadiusDirectional.only(
              topStart: const Radius.circular(20),
              topEnd: const Radius.circular(20),
              bottomStart: Radius.circular(isUser ? 4 : 20),
              bottomEnd: Radius.circular(isUser ? 20 : 4),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              child,
              if (time != null) ...[
                const SizedBox(height: 4),
                Text(time!, style: TextStyle(fontSize: 10.5, color: isUser ? Colors.white70 : P.faint)),
              ],
            ],
          ),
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
            decoration: BoxDecoration(shape: BoxShape.circle, color: P.gold.withValues(alpha: 0.3 + 0.7 * t)),
          );
        }),
      ),
    );
  }
}

// ======================= الإعدادات =======================
class SettingsScreen extends StatefulWidget {
  final AppState state;
  const SettingsScreen({super.key, required this.state});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _key = TextEditingController(text: widget.state.apiKey);
  bool _testing = false;
  String? _result;
  bool _ok = false;
  AppState get s => widget.state;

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
        system: 'Reply with one very short friendly greeting sentence in ${L.lang == 'ar' ? 'Egyptian Arabic' : (L.lang == 'hi' ? 'Hindi' : 'English')}.',
        contents: [
          {
            'role': 'user',
            'parts': [
              {'text': 'Hi'}
            ]
          }
        ],
        maxTokens: 512,
      );
      _ok = true;
      _result = L.t('works', [r]);
    } on AiException catch (e) {
      _ok = false;
      _result = e.message;
    } catch (_) {
      _ok = false;
      _result = L.t('e_unexp');
    }
    if (mounted) setState(() => _testing = false);
  }

  Widget _sec(String title, Widget child) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: cardDeco(radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: P.muted)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
          children: [
            _sec(
              L.t('language'),
              Wrap(
                spacing: 8,
                children: [
                  for (final e in kLangs.entries)
                    ChoiceChip(label: Text(e.value), selected: s.lang == e.key, onSelected: (_) => s.setLang(e.key)),
                ],
              ),
            ),
            _sec(
              L.t('gender'),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(label: Text(L.t('g_f')), selected: s.gender == 'f', onSelected: (_) => s.setGender('f')),
                  ChoiceChip(label: Text(L.t('g_m')), selected: s.gender == 'm', onSelected: (_) => s.setGender('m')),
                ],
              ),
            ),
            _sec(
              L.t('theme'),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(label: Text(L.t('th_dark')), selected: s.themeMode == 'dark', onSelected: (_) => s.setThemeMode('dark')),
                  ChoiceChip(label: Text(L.t('th_light')), selected: s.themeMode == 'light', onSelected: (_) => s.setThemeMode('light')),
                  ChoiceChip(label: Text(L.t('th_sys')), selected: s.themeMode == 'system', onSelected: (_) => s.setThemeMode('system')),
                ],
              ),
            ),
            if (s.lang == 'ar')
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                decoration: cardDeco(radius: 18),
                child: SwitchListTile(
                  title: Text(L.t('pray_on')),
                  value: s.prayersEnabled,
                  onChanged: s.setPrayersEnabled,
                ),
              ),
            _sec(
              L.t('ai_key'),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _key,
                    obscureText: true,
                    decoration: InputDecoration(
                      hintText: L.t('key_hint'),
                      hintStyle: TextStyle(color: P.faint),
                      filled: true,
                      fillColor: P.surface,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(L.t('key_note'), style: TextStyle(color: P.faint, fontSize: 12)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _testing ? null : _test,
                          icon: _testing
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.wifi_tethering_rounded),
                          label: Text(_testing ? L.t('testing') : L.t('test')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        onPressed: () {
                          s.setApiKey(_key.text);
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L.t('saved'))));
                        },
                        child: Text(L.t('save')),
                      ),
                    ],
                  ),
                  if (_result != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(_result!, style: TextStyle(color: _ok ? P.green : P.red, fontSize: 13, height: 1.4)),
                    ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: s.clearChat,
              icon: const Icon(Icons.delete_sweep_rounded, color: P.red),
              label: Text(L.t('clear_chat'), style: const TextStyle(color: P.red)),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            ),
            const SizedBox(height: 18),
            _sec(
              L.t('about'),
              Row(
                children: [
                  Mascot(mood: s.mood, size: 56),
                  const SizedBox(width: 12),
                  Expanded(child: Text(L.t('about_txt'), style: TextStyle(color: P.muted, height: 1.5))),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
