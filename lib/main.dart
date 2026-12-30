import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:url_launcher/url_launcher.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

// ============================================================
// Shop details for the WhatsApp message footer.
// Fill these in. Leave empty to hide the line.
// ============================================================
const String kDeliveryLine = '🚛 રૂ. 250 થી વધુના ઓર્ડર પર ફ્રી હોમ ડિલિવરી!';
const String kContactLine = ''; // e.g. '📞 +91 XXXXXXXXXX  ઓર્ડર આપવા માટે એડમિનને પર્સનલ મેસેજ કરો.'

// ============================================================
// Colours
// ============================================================
const kForest = Color(0xFF1B4332);
const kCream = Color(0xFFF8F9FA);
const kCoral = Color(0xFFE63946);
const kGreen = Color(0xFF2D6A4F);
const kGrey = Color(0xFF6C757D);

// ============================================================
// Notification
// ============================================================
const kChannelId = 'daily_prices';
const kChannelName = 'દૈનિક ભાવ';
const kChannelDesc = 'સવારે ૧૦ વાગ્યે ભાવ નાખવાની યાદ';
const kNotifTitle = '🥬 સવારના ૧૦ વાગ્યા છે!';
const kNotifBody = 'આજના શાકભાજી અને ફળના ભાવ નાખવા માટે અહીં અડો.';

// ============================================================
// Spoken text
// ============================================================
const kOnboardingText =
    'નમસ્તે! આ એપ વાપરવી સાવ સહેલી છે. તમારે કંઈ જ લખવાનું નથી. '
    'હું એક-એક શાકભાજી અને ફળનું નામ પૂછીશ, તમારે ફક્ત તેનો ભાવ બોલવાનો છે, જેમ કે વીસ રૂપિયા. '
    'મેથી કે પાલક જેવી ભાજી પૂડી પ્રમાણે હોય છે, તો વીસ રૂપિયા પૂડી એમ બોલી શકો. '
    'જો કોઈ શાક કે ફળ આજે ન હોય તો નથી બોલજો. '
    'અને જ્યારે બધા પૂરા થઈ જાય ત્યારે બસ આટલું જ બોલજો. '
    'છેલ્લે વોટ્સએપ ખૂલશે, ત્યાં તાજા શાકભાજીવાળા ગ્રુપ પર એક વાર દબાવીને મોકલો બટન દબાવજો. '
    'ચાલો શરૂ કરીએ!';

const kGreetingText = 'નમસ્તે! ચાલો આજના શાકભાજી અને ફળના ભાવ લખીએ.';

// ============================================================
// Categories (same order and headings as the shop's WhatsApp format)
// ============================================================
const kCatDaily = 'રોજિંદા શાકભાજી';
const kCatGreen = 'લીલા શાકભાજી';
const kCatHerb = 'ભાજી અને મસાલા';
const kCatFruit = 'ફળ';
const kCatOther = 'બીજું';

const List<String> kCategoryOrder = [kCatDaily, kCatGreen, kCatHerb, kCatFruit, kCatOther];

const Map<String, String> kCategoryEmoji = {
  kCatDaily: '🥔',
  kCatGreen: '🥦',
  kCatHerb: '🌿',
  kCatFruit: '🍎',
  kCatOther: '🥗',
};

// ============================================================
// Units. Every item has a default unit. The shopkeeper can say a
// different unit when giving the price, for that day only.
// ============================================================
const String kUnitKg = 'કિલો';
const String kUnit250g = '૨૫૦ ગ્રામ';
const String kUnit500g = '૫૦૦ ગ્રામ';
const String kUnitNang = 'નંગ';
const String kUnitPudi = 'પૂડી';

/// Spoken or typed unit phrases. Keys are checked in this order, so longer
/// phrases come first. Digits here are ASCII because input is converted first.
const Map<String, String> kUnitAliases = {
  'પા કિલો': kUnit250g,
  'અઢીસો ગ્રામ': kUnit250g,
  '250 ગ્રામ': kUnit250g,
  'અડધો કિલો': kUnit500g,
  'અડધા કિલો': kUnit500g,
  'પાંચસો ગ્રામ': kUnit500g,
  '500 ગ્રામ': kUnit500g,
  'કિલો': kUnitKg,
  'નંગ': kUnitNang,
  'પૂડી': kUnitPudi,
  'પૂડો': kUnitPudi,
  'પૂડા': kUnitPudi,
  'જોડી': kUnitPudi,
  'ભાજી': kUnitPudi,
};

// ============================================================
// Item data
// ============================================================
class Veg {
  final String name;
  final String unit;
  final String category;
  final String emoji;
  const Veg(this.name, this.unit, this.category, this.emoji);
}

const List<Veg> kSeasonalItems = [
  // રોજિંદા શાકભાજી
  Veg('ટામેટા', kUnitKg, kCatDaily, '🍅'),
  Veg('બટાકા', kUnitKg, kCatDaily, '🥔'),
  Veg('ડુંગળી', kUnitKg, kCatDaily, '🧅'),

  // લીલા શાકભાજી
  Veg('ફ્લાવર', kUnitKg, kCatGreen, '🥦'),
  Veg('કોબી', kUnitKg, kCatGreen, '🥬'),
  Veg('રીંગણ', kUnitKg, kCatGreen, '🍆'),
  Veg('ભીંડા', kUnitKg, kCatGreen, '🥬'),
  Veg('દૂધી', kUnit500g, kCatGreen, '🥒'),
  Veg('કારેલા', kUnitKg, kCatGreen, '🥒'),
  Veg('ગવાર', kUnitKg, kCatGreen, '🫛'),
  Veg('ચોળી', kUnitKg, kCatGreen, '🫘'),
  Veg('તુવેર', kUnitKg, kCatGreen, '🫛'),
  Veg('વટાણા', kUnit500g, kCatGreen, '🫛'),
  Veg('ગાજર', kUnit500g, kCatGreen, '🥕'),
  Veg('મૂળા', kUnitKg, kCatGreen, '🥕'),
  Veg('બીટ', kUnitKg, kCatGreen, '🟣'),
  Veg('ગલકા', kUnitKg, kCatGreen, '🥒'),
  Veg('તુરિયા', kUnitKg, kCatGreen, '🥒'),
  Veg('પરવળ', kUnitKg, kCatGreen, '🥒'),
  Veg('ટીંડોળા', kUnitKg, kCatGreen, '🥒'),
  Veg('સક્કરિયા', kUnitKg, kCatGreen, '🍠'),
  Veg('સુરણ', kUnitKg, kCatGreen, '🥔'),
  Veg('કેપ્સિકમ', kUnitKg, kCatGreen, '🫑'),
  Veg('કાકડી', kUnitKg, kCatGreen, '🥒'),
  Veg('પાપડી', kUnitKg, kCatGreen, '🫛'),
  Veg('કંકોડા', kUnitKg, kCatGreen, '🥒'),

  // ભાજી અને મસાલા
  Veg('પાલક', kUnitPudi, kCatHerb, '🥬'),
  Veg('મેથી', kUnitPudi, kCatHerb, '🌿'),
  Veg('કોથમીર', kUnitPudi, kCatHerb, '🌿'),
  Veg('લીલા મરચા', kUnit250g, kCatHerb, '🌶️'),
  Veg('લીંબુ', kUnit250g, kCatHerb, '🍋'),
  Veg('લસણ', kUnit250g, kCatHerb, '🧄'),
  Veg('આદુ', kUnit250g, kCatHerb, '🫚'),
  Veg('ફુદીનો', kUnitPudi, kCatHerb, '🌿'),
  Veg('મીઠો લીમડો', kUnitPudi, kCatHerb, '🌿'),

  // ફળ
  Veg('કેળાં', kUnitKg, kCatFruit, '🍌'),
  Veg('પપૈયું', kUnitNang, kCatFruit, '🍈'),
  Veg('સકરટેટી', kUnitNang, kCatFruit, '🍈'),
  Veg('તરબૂચ', kUnitNang, kCatFruit, '🍉'),
  Veg('સફરજન', kUnitKg, kCatFruit, '🍎'),
  Veg('કેરી', kUnitKg, kCatFruit, '🥭'),
  Veg('દાડમ', kUnitKg, kCatFruit, '🍎'),
  Veg('જામફળ', kUnitKg, kCatFruit, '🍐'),
  Veg('ચીકુ', kUnitKg, kCatFruit, '🍐'),
  Veg('નારંગી', kUnitKg, kCatFruit, '🍊'),
  Veg('મોસંબી', kUnitKg, kCatFruit, '🍊'),
  Veg('દ્રાક્ષ', kUnitKg, kCatFruit, '🍇'),
  Veg('અનાનસ', kUnitNang, kCatFruit, '🍍'),
  Veg('સીતાફળ', kUnitKg, kCatFruit, '🍏'),
  Veg('બોર', kUnitKg, kCatFruit, '🍒'),
];

// ============================================================
// Gujarati text helpers
// ============================================================
const List<String> kGujDigits = ['૦', '૧', '૨', '૩', '૪', '૫', '૬', '૭', '૮', '૯'];

String toGujNum(int n) =>
    n.toString().split('').map((c) => kGujDigits[int.parse(c)]).join();

/// Converts Gujarati digits (૦-૯) to ASCII (0-9).
String gujToAscii(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    if (r >= 0x0AE6 && r <= 0x0AEF) {
      b.write(r - 0x0AE6);
    } else {
      b.writeCharCode(r);
    }
  }
  return b.toString();
}

/// Keeps only Gujarati letters, ASCII letters and digits, separated by single spaces.
String normalizeText(String s) => s
    .replaceAll(RegExp(r'[^\u0A80-\u0AFFa-zA-Z0-9\s]', unicode: true), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

// Spoken Gujarati numbers
const Map<String, int> kNumWords = {
  'એક': 1, 'બે': 2, 'ત્રણ': 3, 'ચાર': 4, 'પાંચ': 5, 'છ': 6, 'સાત': 7,
  'આઠ': 8, 'નવ': 9, 'દસ': 10, 'અગિયાર': 11, 'બાર': 12, 'તેર': 13,
  'ચૌદ': 14, 'પંદર': 15, 'સોળ': 16, 'સત્તર': 17, 'અઢાર': 18,
  'ઓગણીસ': 19, 'વીસ': 20, 'પચીસ': 25, 'પચ્ચીસ': 25, 'ત્રીસ': 30,
  'ચાલીસ': 40, 'પચાસ': 50, 'સાઠ': 60, 'સિત્તેર': 70, 'એંસી': 80,
  'નેવું': 90, 'સો': 100, 'દોઢસો': 150, 'અઢીસો': 250, 'સવાસો': 125,
  'બસો': 200, 'ત્રણસો': 300, 'ચારસો': 400, 'પાંચસો': 500, 'છસો': 600,
  'સાતસો': 700, 'આઠસો': 800, 'નવસો': 900, 'હજાર': 1000,
};

// "સવા સો" / "દોઢ સો" / "અઢી સો" written as two words
const Map<String, int> kPrefixHundreds = {
  'સવા': 125,
  'દોઢ': 150,
  'અઢી': 250,
};

const List<String> kExtraWords = [
  'રૂપિયા', 'રુપિયા', 'ભાવ', 'કિલો', 'ગ્રામ', 'નો', 'નું', 'છે', 'ના', 'હા',
  'દીઠ', 'માં', 'વેચાય', 'છે',
];

// Answers while asking for a price
const List<String> kStopWords = ['બસ આટલું જ', 'બસ આટલું', 'પૂરું', 'પૂરું થયું'];
const List<String> kYesterdayWords = ['કાલ વાળો', 'કાલ વાળો ભાવ', 'એ જ', 'કાલનો', 'કાલ નો', 'ગઈકાલ', 'ગઇકાલ'];
const List<String> kSkipWords = ['નથી', 'ના', 'આગળ', 'આજે નથી', 'નહીં', 'નહિ'];

// Yes / no answers
const List<String> kYesWords = ['હા', 'હા મોકલો', 'મોકલો', 'બરાબર', 'બરોબર', 'સાચું', 'ઓકે'];
const List<String> kNoWords = ['ના', 'નહીં', 'ખોટું'];

bool containsAny(String text, List<String> words) {
  final padded = ' ${normalizeText(text)} ';
  return words.any((w) => padded.contains(' $w '));
}

bool _isNumberish(String token) =>
    RegExp(r'^\d+$').hasMatch(token) ||
    kNumWords.containsKey(token) ||
    kPrefixHundreds.containsKey(token);

/// Finds the first number in a spoken or typed phrase.
int? parseNumber(String raw) {
  final s = gujToAscii(raw);
  final digits = RegExp(r'\d+').firstMatch(s);
  if (digits != null) return int.tryParse(digits.group(0)!);

  final tokens = normalizeText(s).split(' ').where((t) => t.isNotEmpty).toList();
  for (int i = 0; i < tokens.length; i++) {
    final t = tokens[i];
    if (i + 1 < tokens.length &&
        tokens[i + 1] == 'સો' &&
        kPrefixHundreds.containsKey(t)) {
      return kPrefixHundreds[t];
    }
    if (kNumWords.containsKey(t)) return kNumWords[t];
  }
  return null;
}

/// Returns the unit if the phrase names one (for example "પૂડી", "પા કિલો").
String? detectUnit(String raw) {
  final s = gujToAscii(raw);
  for (final entry in kUnitAliases.entries) {
    if (containsAny(s, [entry.key])) return entry.value;
  }
  return null;
}

/// Removes unit words, so "૨૫૦ ગ્રામ વીસ" or "પૂડી વીસ" leaves just the number.
String stripUnits(String raw) {
  var s = ' ${normalizeText(gujToAscii(raw))} ';
  for (final key in kUnitAliases.keys) {
    s = s.replaceAll(' $key ', ' ');
  }
  return s;
}

// ============================================================
// Result of asking for one price
// ============================================================
class _PriceAnswer {
  final int? price;
  final String? unit; // null means "same as the default unit"
  const _PriceAnswer(this.price, [this.unit]);
}

// ============================================================
// Data class for a newly spoken item
// ============================================================
class _NewVeg {
  final String name;
  final int price;
  final String? unit; // null until asked
  const _NewVeg(this.name, this.price, [this.unit]);
}

class _Cancelled implements Exception {}

// ============================================================
// App
// ============================================================
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TajaApp());
}

class TajaApp extends StatelessWidget {
  const TajaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'તાજા શાકભાજીવાળા',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: kForest),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final FlutterTts _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();
  final FlutterLocalNotificationsPlugin _notif = FlutterLocalNotificationsPlugin();

  late SharedPreferences _prefs;

  bool _sttReady = false;
  String _sttLocale = 'gu-IN';

  bool _sessionRunning = false;
  bool _cancel = false;
  bool _stopRequested = false;

  bool _speaking = false;
  bool _listening = false;
  String _statusText = 'તૈયાર છું';

  String _currentName = '';
  String _currentUnit = '';
  String _currentCategory = '';
  int _currentIndex = 0;
  int _total = 0;

  List<Veg> _customItems = [];
  Map<String, int> _todayPrices = {};
  Map<String, int> _prevPrices = {};
  Map<String, String> _todayUnits = {}; // unit for today, only where it differs from default

  Completer<String>? _pending;
  String _lastHeard = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  void _ui(VoidCallback f) {
    if (mounted) setState(f);
  }

  // --------------------------------------------------------
  // Startup
  // --------------------------------------------------------
  Future<void> _init() async {
    _prefs = await SharedPreferences.getInstance();
    final firstTime = _prefs.getBool('isFirstLaunch') ?? true;

    await _setupTts();
    await _setupStt();
    await _setupNotifications(firstTime: firstTime);

    // Custom items are stored as "name|unit"
    _customItems = (_prefs.getStringList('custom_vegs') ?? []).map((s) {
      final parts = s.split('|');
      final unit = parts.length > 1 ? parts[1] : kUnitKg;
      return Veg(parts[0], unit, kCatOther, '🥗');
    }).toList();
    _loadPriceMemory();

    await _prefs.setBool('isFirstLaunch', false);
    await _startSession(firstTime: firstTime);
  }

  Future<void> _setupTts() async {
    await _tts.awaitSpeakCompletion(true);
    await _tts.setLanguage('gu-IN');
    await _tts.setVolume(1.0);
    await _tts.setSpeechRate(0.42);
    // Pitch lowered for a deeper, calmer voice. Most Android engines do not
    // expose gender, so this is the main way to get a male-sounding voice.
    await _tts.setPitch(0.88);

    try {
      final raw = await _tts.getVoices;
      if (raw is List) {
        final voices = raw
            .whereType<Map>()
            .map((m) => Map<String, dynamic>.from(m))
            .toList();
        final gu = voices
            .where((v) => (v['locale'] ?? '').toString().toLowerCase().startsWith('gu'))
            .toList();
        if (gu.isNotEmpty) {
          final male = gu.where((v) {
            final n = (v['name'] ?? '').toString().toLowerCase();
            return n.contains('male') && !n.contains('female');
          }).toList();
          final chosen = male.isNotEmpty ? male.first : gu.first;
          await _tts.setVoice({
            'name': chosen['name'].toString(),
            'locale': chosen['locale'].toString(),
          });
        }
      }
    } catch (e) {
      debugPrint('voice selection failed: $e');
    }
  }

  Future<void> _setupStt() async {
    try {
      _sttReady = await _stt.initialize(
        onError: (e) => debugPrint('stt error: ${e.errorMsg}'),
        onStatus: (s) => debugPrint('stt status: $s'),
      );
      final locales = await _stt.locales();
      final hasGujarati = locales.any((l) => l.localeId.toLowerCase().startsWith('gu'));
      if (!hasGujarati) _sttLocale = 'hi-IN'; // closest fallback that is not English
    } catch (e) {
      _sttReady = false;
      debugPrint('stt init failed: $e');
    }
  }

  Future<void> _setupNotifications({required bool firstTime}) async {
    const init = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _notif.initialize(
      init,
      onDidReceiveNotificationResponse: (NotificationResponse r) {
        _startSession(firstTime: false);
      },
    );

    final android = _notif.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await android?.createNotificationChannel(const AndroidNotificationChannel(
      kChannelId,
      kChannelName,
      description: kChannelDesc,
      importance: Importance.max,
    ));
    await android?.requestNotificationsPermission();
    if (firstTime) {
      // Android 14+ may open a settings page here. The son can allow it once.
      try {
        await android?.requestExactAlarmsPermission();
      } catch (e) {
        debugPrint('exact alarm permission: $e');
      }
    }

    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
    await _scheduleDaily10am();
  }

  Future<void> _scheduleDaily10am() async {
    final now = tz.TZDateTime.now(tz.local);
    var when = tz.TZDateTime(tz.local, now.year, now.month, now.day, 10);
    if (!when.isAfter(now)) when = when.add(const Duration(days: 1));

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        kChannelId,
        kChannelName,
        channelDescription: kChannelDesc,
        importance: Importance.max,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
      ),
    );

    try {
      await _notif.zonedSchedule(
        1,
        kNotifTitle,
        kNotifBody,
        when,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'daily',
      );
    } catch (e) {
      // Exact alarms not allowed: fall back to a slightly inexact daily alarm.
      debugPrint('exact schedule failed, using inexact: $e');
      await _notif.zonedSchedule(
        1,
        kNotifTitle,
        kNotifBody,
        when,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'daily',
      );
    }
  }

  // --------------------------------------------------------
  // Price and unit memory (today / yesterday)
  // --------------------------------------------------------
  String _dateKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  Map<String, int> _decodeMap(String? s) {
    if (s == null || s.isEmpty) return {};
    final m = jsonDecode(s) as Map<String, dynamic>;
    return m.map((k, v) => MapEntry(k, (v as num).toInt()));
  }

  Map<String, String> _decodeStrMap(String? s) {
    if (s == null || s.isEmpty) return {};
    final m = jsonDecode(s) as Map<String, dynamic>;
    return m.map((k, v) => MapEntry(k, v.toString()));
  }

  void _loadPriceMemory() {
    final today = _dateKey(DateTime.now());
    final storedDate = _prefs.getString('prices_date');
    final storedToday = _decodeMap(_prefs.getString('prices_today'));

    if (storedDate == null) {
      _prevPrices = {};
      _todayPrices = {};
      _todayUnits = {};
    } else if (storedDate == today) {
      _prevPrices = _decodeMap(_prefs.getString('prices_prev'));
      _todayPrices = storedToday;
      _todayUnits = _decodeStrMap(_prefs.getString('prices_units'));
    } else {
      // New day: yesterday's prices are whatever was saved last
      _prevPrices = storedToday;
      _todayPrices = {};
      _todayUnits = {};
    }
  }

  Future<void> _saveDay() async {
    await _prefs.setString('prices_date', _dateKey(DateTime.now()));
    await _prefs.setString('prices_today', jsonEncode(_todayPrices));
    await _prefs.setString('prices_prev', jsonEncode(_prevPrices));
    await _prefs.setString('prices_units', jsonEncode(_todayUnits));
  }

  List<Veg> _allItems() => [...kSeasonalItems, ..._customItems];

  /// Today's unit for an item: the one said by voice, or the default.
  String _unitFor(Veg v) => _todayUnits[v.name] ?? v.unit;

  // --------------------------------------------------------
  // Speech in / out
  // --------------------------------------------------------
  Future<void> _say(String text) async {
    if (_cancel) throw _Cancelled();
    _ui(() {
      _speaking = true;
      _listening = false;
      _statusText = 'હું બોલું છું, સાંભળો...';
    });
    await _tts.speak(text);
    _ui(() {
      _speaking = false;
    });
    if (_cancel) throw _Cancelled();
    await Future.delayed(const Duration(milliseconds: 350));
  }

  Future<String> _listenAnswer() async {
    if (_cancel) throw _Cancelled();
    if (!_sttReady) return '';

    _ui(() {
      _listening = true;
      _speaking = false;
      _statusText = 'હવે તમે બોલો...';
    });

    final completer = Completer<String>();
    _pending = completer;
    _lastHeard = '';
    String heard = '';

    try {
      await _stt.listen(
        localeId: _sttLocale,
        listenFor: const Duration(seconds: 12),
        pauseFor: const Duration(seconds: 3),
        listenOptions: SpeechListenOptions(
          partialResults: true,
          listenMode: ListenMode.dictation,
          cancelOnError: true,
        ),
        onResult: (r) {
          _lastHeard = r.recognizedWords;
          if (r.finalResult && !completer.isCompleted) {
            completer.complete(_lastHeard);
          }
        },
      );
      heard = await completer.future.timeout(
        const Duration(seconds: 16),
        onTimeout: () => _lastHeard,
      );
      await _stt.stop();
    } catch (e) {
      debugPrint('listen error: $e');
      heard = '';
    }

    _pending = null;
    _ui(() => _listening = false);
    if (_cancel) throw _Cancelled();
    return heard.trim();
  }

  // --------------------------------------------------------
  // Session flow
  // --------------------------------------------------------
  Future<void> _startSession({required bool firstTime}) async {
    if (_sessionRunning || !mounted) return;
    _sessionRunning = true;
    _cancel = false;
    _stopRequested = false;
    await WakelockPlus.enable();

    try {
      await _say(firstTime ? kOnboardingText : kGreetingText);
      await _collectPrices();
      await _askNewItems();
      await _confirmAndSend();
    } on _Cancelled {
      // Restarted by the user; nothing else to do.
    } catch (e) {
      debugPrint('session error: $e');
    } finally {
      _sessionRunning = false;
      await WakelockPlus.disable();
      _ui(() {
        _speaking = false;
        _listening = false;
        _statusText = 'તૈયાર છું';
        _currentName = '';
        _currentUnit = '';
        _currentCategory = '';
        _currentIndex = 0;
        _total = 0;
      });
    }
  }

  Future<void> _restart({required bool firstTime}) async {
    _cancel = true;
    if (_pending != null && !_pending!.isCompleted) _pending!.complete('');
    await _tts.stop();
    await _stt.cancel();
    while (_sessionRunning) {
      await Future.delayed(const Duration(milliseconds: 100));
    }
    await _startSession(firstTime: firstTime);
  }

  Future<void> _collectPrices() async {
    final list = _allItems();
    _ui(() => _total = list.length);

    for (int i = 0; i < list.length; i++) {
      final v = list[i];
      final unit = _unitFor(v);
      _ui(() {
        _currentIndex = i + 1;
        _currentName = v.name;
        _currentUnit = unit;
        _currentCategory = v.category;
      });

      await _say('${v.name}, $unit દીઠ ભાવ શું છે?');
      final ans = await _askPriceFor(v.name, unit);

      if (_stopRequested) {
        // "બસ આટલું જ": everything not yet asked is treated as unavailable
        _ui(() {
          for (int j = i; j < list.length; j++) {
            _todayPrices.remove(list[j].name);
            _todayUnits.remove(list[j].name);
          }
        });
        break;
      }

      _ui(() {
        if (ans.price == null) {
          _todayPrices.remove(v.name);
          _todayUnits.remove(v.name);
        } else {
          _todayPrices[v.name] = ans.price!;
          // Save the unit only when it was said or differs from the default
          _todayUnits[v.name] = ans.unit ?? v.unit;
        }
      });
    }
  }

  Future<_PriceAnswer> _askPriceFor(String name, String unit) async {
    for (int attempt = 0; attempt < 2; attempt++) {
      final heard = await _listenAnswer();

      if (heard.isEmpty) {
        await _say('સંભળાયું નહીં. ફરીથી બોલો.');
        continue;
      }
      if (containsAny(heard, kStopWords)) {
        _stopRequested = true;
        return const _PriceAnswer(null);
      }
      if (containsAny(heard, kYesterdayWords)) {
        final prev = _prevPrices[name];
        if (prev == null) {
          await _say('કાલનો ભાવ મળ્યો નથી. આજે ભાવ બોલો.');
          continue;
        }
        await _say('ઠીક છે, કાલનો ભાવ ${toGujNum(prev)} રૂપિયા લખ્યો છે.');
        return _PriceAnswer(prev);
      }
      if (containsAny(heard, kSkipWords)) return const _PriceAnswer(null);

      final n = parseNumber(stripUnits(heard));
      if (n != null) return _PriceAnswer(n, detectUnit(heard));

      await _say('ભાવ સમજાયો નહીં. ફરીથી ભાવ બોલો.');
    }
    return const _PriceAnswer(null);
  }

  _NewVeg? _parseNewItem(String raw) {
    final price = parseNumber(stripUnits(raw));
    if (price == null) return null;

    final tokens = normalizeText(gujToAscii(stripUnits(raw)))
        .split(' ')
        .where((t) => t.isNotEmpty && !_isNumberish(t))
        .where((t) => !kExtraWords.contains(t))
        .toList();
    final name = tokens.join(' ');
    if (name.isEmpty) return null;
    return _NewVeg(name, price, detectUnit(raw));
  }

  Future<void> _askNewItems() async {
    for (int round = 0; round < 5; round++) {
      await _say('બીજું કોઈ નવું શાક કે ફળ ઉમેરવું છે? નામ અને ભાવ બોલો, અથવા ના બોલો.');
      final heard = await _listenAnswer();
      if (heard.isEmpty || containsAny(heard, kNoWords)) return;

      _NewVeg? cand = _parseNewItem(heard);
      if (cand == null) {
        await _say('નામ કે ભાવ સમજાયો નહીં. નામ અને ભાવ ફરીથી બોલો.');
        final again = await _listenAnswer();
        cand = again.isEmpty ? null : _parseNewItem(again);
        if (cand == null) continue;
      }

      cand = await _ensureUnit(cand);
      final verified = await _verifyNewItem(cand);
      if (verified != null) await _addNewItem(verified);
    }
  }

  /// Asks how the new item is sold, if it was not said with the price.
  Future<_NewVeg> _ensureUnit(_NewVeg c) async {
    if (c.unit != null) return c;
    await _say(
        '${c.name} કિલો, ૨૫૦ ગ્રામ, ૫૦૦ ગ્રામ, નંગ કે પૂડી માં વેચાય છે? બોલો.');
    final ans = await _listenAnswer();
    return _NewVeg(c.name, c.price, detectUnit(ans) ?? kUnitKg);
  }

  Future<_NewVeg?> _verifyNewItem(_NewVeg first) async {
    var cand = first;
    for (int i = 0; i < 3; i++) {
      await _say(
          'નવું નામ ${cand.name}, ભાવ ${toGujNum(cand.price)} રૂપિયા, ${cand.unit}. શું આ સાચું છે? હા કે ના બોલો.');
      final ans = await _listenAnswer();

      if (containsAny(ans, kYesWords)) return cand;

      if (containsAny(ans, kNoWords)) {
        await _say('ઠીક છે, નામ અને ભાવ ફરીથી બોલો.');
        final again = await _listenAnswer();
        final p = again.isEmpty ? null : _parseNewItem(again);
        if (p != null) {
          cand = _NewVeg(p.name, p.price, p.unit ?? cand.unit);
        }
      } else {
        await _say('સમજાયું નહીં. હા કે ના બોલો.');
      }
    }
    return null;
  }

  Future<void> _addNewItem(_NewVeg v) async {
    final unit = v.unit ?? kUnitKg;
    _ui(() {
      _todayPrices[v.name] = v.price;
      _todayUnits[v.name] = unit;
      final exists = kSeasonalItems.any((s) => s.name == v.name) ||
          _customItems.any((c) => c.name == v.name);
      if (!exists) _customItems.add(Veg(v.name, unit, kCatOther, '🥗'));
    });
    await _prefs.setStringList(
        'custom_vegs', _customItems.map((c) => '${c.name}|${c.unit}').toList());
  }

  /// Builds the WhatsApp message in the shop's format.
  /// Unavailable items are left out, as in the shop's sample message.
  String _buildMessage() {
    final now = DateTime.now();
    final date = '${now.day.toString().padLeft(2, '0')}/'
        '${now.month.toString().padLeft(2, '0')}/'
        '${(now.year % 100).toString().padLeft(2, '0')}';

    final b = StringBuffer();
    b.writeln('🥬 *તાજા શાકભાજીવાળા (Taza Sabji Wala)* 🥬');
    b.writeln('_ઘર બેઠા મેળવો એકદમ તાજા, ગ્રીન અને દેશી શાકભાજી અને ફળ!_');
    b.writeln();
    b.writeln('📅 *આજનો ભાવ:* $date');
    b.writeln('━━━━━━━━━━━━━━━━━━');

    final items = _allItems();
    for (final cat in kCategoryOrder) {
      final inCat = items
          .where((v) => v.category == cat && _todayPrices[v.name] != null)
          .toList();
      if (inCat.isEmpty) continue;

      b.writeln();
      b.writeln('${kCategoryEmoji[cat]} *$cat*');
      for (final v in inCat) {
        // Units are written with ASCII digits, like the shop's sample message
        final unit = gujToAscii(_unitFor(v));
        b.writeln('• ${v.emoji} ${v.name} — *₹${_todayPrices[v.name]}* / $unit');
      }
    }

    b.writeln();
    b.writeln('━━━━━━━━━━━━━━━━━━');
    if (kDeliveryLine.isNotEmpty) b.writeln(kDeliveryLine);
    if (kContactLine.isNotEmpty) b.writeln(kContactLine);
    return b.toString();
  }

  Future<void> _confirmAndSend() async {
    final list = _allItems().where((v) => _todayPrices[v.name] != null).toList();

    await _say('આજનું લિસ્ટ આ પ્રમાણે છે.');
    for (int i = 0; i < list.length; i += 6) {
      final chunk = list.skip(i).take(6).map((v) {
        return '${v.name} ${toGujNum(_todayPrices[v.name]!)} રૂપિયા ${_unitFor(v)}';
      }).join(', ');
      await _say(chunk);
    }
    final notSet = _allItems().where((v) => _todayPrices[v.name] == null).length;
    if (notSet > 0) {
      await _say('બાકીના ${toGujNum(notSet)} શાક કે ફળ આજે નથી.');
    }

    await _say('શું આ લિસ્ટ તાજા શાકભાજીવાળા ગ્રુપમાં મોકલી દઉં? હા કે ના બોલો.');
    await _saveDay();

    final ans = await _listenAnswer();
    if (containsAny(ans, kYesWords)) {
      await _sendToWhatsApp();
    } else if (containsAny(ans, kNoWords)) {
      await _say('ઠીક છે, મેસેજ મોકલ્યો નથી.');
    } else {
      await _say('સમજાયું નહીં. મેસેજ મોકલવો હોય તો હા બોલો.');
    }
  }

  Future<void> _sendToWhatsApp() async {
    final msg = _buildMessage();
    final uri = Uri.parse('whatsapp://send?text=${Uri.encodeComponent(msg)}');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        // WhatsApp not found: fall back to the normal share sheet
        await Share.share(msg);
      }
      await _say('મેસેજ તૈયાર છે. વોટ્સએપમાં તાજા શાકભાજીવાળા ગ્રુપ પસંદ કરીને મોકલો બટન દબાવો.');
    } catch (e) {
      debugPrint('share failed: $e');
      await _say('વોટ્સએપ ખોલી શકાયું નહીં.');
    }
  }

  // --------------------------------------------------------
  // UI
  // --------------------------------------------------------
  Widget _hintBubble(String quote, String desc) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x331B4332), width: 2),
      ),
      child: Text.rich(
        TextSpan(
          style: const TextStyle(fontSize: 24, color: kForest),
          children: [
            const TextSpan(text: '💬 '),
            TextSpan(
              text: quote,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            TextSpan(
              text: '  $desc',
              style: const TextStyle(fontSize: 22, color: kGrey),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _tts.stop();
    _stt.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color circleColor = _listening ? kCoral : (_speaking ? kGreen : kForest);
    final String icon = _listening ? '🎙️' : (_speaking ? '🔊' : '🥬');

    return Scaffold(
      backgroundColor: kCream,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Top bar
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'તાજા શાકભાજીવાળા',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: kForest,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _restart(firstTime: true),
                    child: const Text(
                      'મદદ (કેવી રીતે વાપરવું)',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: kForest,
                      ),
                    ),
                  ),
                ],
              ),

              // Giant state circle + current item
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 400),
                        width: 230,
                        height: 230,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: circleColor,
                          boxShadow: [
                            BoxShadow(
                              color: circleColor.withAlpha(90),
                              blurRadius: 30,
                              spreadRadius: 6,
                            ),
                          ],
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(icon, style: const TextStyle(fontSize: 60)),
                              const SizedBox(height: 8),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                child: Text(
                                  _statusText,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 24,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (_currentName.isNotEmpty) ...[
                        Text(
                          _currentName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.w800,
                            color: kForest,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _currentCategory,
                          style: const TextStyle(fontSize: 22, color: kGrey),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _currentUnit,
                          style: const TextStyle(fontSize: 24, color: kGrey),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${toGujNum(_currentIndex)} / ${toGujNum(_total)}',
                          style: const TextStyle(fontSize: 24, color: kForest),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // Hint bubbles
              _hintBubble('"વીસ રૂપિયા"', '(ભાવ બોલવા)'),
              _hintBubble('"વીસ રૂપિયા પૂડી"', '(પૂડી કે કિલો બદલવા)'),
              _hintBubble('"આજે નથી"', '(શાક કે ફળ ન હોય તો)'),
              _hintBubble('"બસ આટલું જ"', '(લિસ્ટ પૂરું કરવા)'),

              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                height: 64,
                child: ElevatedButton(
                  onPressed: () => _restart(firstTime: false),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kForest,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'ફરી શરૂ કરો',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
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
