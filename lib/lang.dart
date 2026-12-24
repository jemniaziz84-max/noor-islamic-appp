import 'package:flutter/material.dart' as mat;
import 'package:shared_preferences/shared_preferences.dart';

final mat.ValueNotifier<bool> arabicUi = mat.ValueNotifier<bool>(false);

Future<void> loadLang() async {
  final p = await SharedPreferences.getInstance();
  arabicUi.value = p.getBool('arabicUi') ?? false;
}

Future<void> toggleLang() async {
  arabicUi.value = !arabicUi.value;
  final p = await SharedPreferences.getInstance();
  await p.setBool('arabicUi', arabicUi.value);
}

const _ar = <String, String>{
  // titles and navigation
  'Prayer Times': 'مواقيت الصلاة',
  'Quran': 'القرآن الكريم',
  'Qibla': 'القبلة',
  'Adhkar': 'الأذكار',
  'Tasbih': 'المسبحة',
  'Prayer': 'الصلاة',
  // tasbih
  'Custom dhikr': 'ذكر مخصص',
  'Type your dhikr': 'اكتب ذكرك',
  'Cancel': 'إلغاء',
  'Add': 'إضافة',
  'Reset': 'إعادة تعيين',
  // quran
  'Download the Quran once (Arabic + French + English).\nAfter that it works offline.':
      'حمّل القرآن مرة واحدة (العربية + الفرنسية + الإنجليزية).\nوبعدها يعمل بدون إنترنت.',
  'Download': 'تحميل',
  'Failed. Check your internet and try again.': 'فشل التحميل. تحقق من الإنترنت وحاول مرة أخرى.',
  'Starting ...': 'جارٍ البدء ...',
  'Saving ...': 'جارٍ الحفظ ...',
  'Reading progress': 'تقدّم القراءة',
  'Tap to resume': 'اضغط للمتابعة',
  'Tap any ayah while reading to save your place': 'اضغط على أي آية أثناء القراءة لحفظ موضعك',
  'Bookmarks': 'العلامات المرجعية',
  'No bookmarks yet': 'لا توجد علامات بعد',
  'Arabic only': 'العربية فقط',
  'Audio needs an internet connection': 'الصوت يحتاج إلى اتصال بالإنترنت',
  // prayer times
  'Prayer times need your location (used only on your phone).':
      'مواقيت الصلاة تحتاج إلى موقعك (يُستخدم على هاتفك فقط).',
  'Find my location': 'حدّد موقعي',
  'Finding your location ...': 'جارٍ تحديد موقعك ...',
  'Please turn on location (GPS) and try again.': 'يرجى تشغيل الموقع (GPS) ثم المحاولة مرة أخرى.',
  'Location permission is needed for accurate prayer times.':
      'إذن الموقع مطلوب للحصول على مواقيت دقيقة.',
  'Could not get your location. Try again.': 'تعذّر تحديد موقعك. حاول مرة أخرى.',
  'Next prayer': 'الصلاة القادمة',
  'Fajr': 'الفجر',
  'Dhuhr': 'الظهر',
  'Asr': 'العصر',
  'Maghrib': 'المغرب',
  'Isha': 'العشاء',
  'Calculation method (choose the one your local mosque follows)':
      'طريقة الحساب (اختر ما يتبعه مسجدك)',
  'Muslim World League': 'رابطة العالم الإسلامي',
  'Egyptian': 'الهيئة المصرية',
  'Umm al-Qura (Makkah)': 'أم القرى (مكة المكرمة)',
  'Karachi': 'كراتشي',
  'North America': 'أمريكا الشمالية',
  'Prayer time notification': 'تنبيه وقت الصلاة',
  'Reminder 10 min before': 'تذكير قبل 10 دقائق',
  'Test notification': 'تجربة التنبيه',
  'Update my location': 'تحديث موقعي',
  'Notification test failed.': 'فشلت تجربة التنبيه.',
  'Could not schedule notifications.': 'تعذّرت جدولة التنبيهات.',
  // qibla
  'Open the Prayer tab once so the app knows your location, then tap Refresh.':
      'افتح تبويب الصلاة مرة واحدة ليعرف التطبيق موقعك، ثم اضغط تحديث.',
  'Refresh': 'تحديث',
  'Waiting for the compass ...\nMove your phone in a figure 8 to calibrate it.':
      'بانتظار البوصلة ...\nحرّك هاتفك على شكل الرقم 8 لمعايرتها.',
  'You are facing the Qibla': 'أنت تواجه القبلة',
  'Turn until the arrow points to the Kaaba': 'استدر حتى يشير السهم إلى الكعبة',
  // adhkar
  'Morning Adhkar': 'أذكار الصباح',
  'Evening Adhkar': 'أذكار المساء',
  'After-prayer Adhkar': 'أذكار بعد الصلاة',
  'Before-sleep Adhkar': 'أذكار النوم',
  'When waking up': 'عند الاستيقاظ',
  'Mosque': 'المسجد',
  'Home': 'المنزل',
  'Food and drink': 'الطعام والشراب',
  'Travel': 'السفر',
  'Anxiety and distress': 'الهم والحزن',
  'Protection': 'الحماية',
  'Forgiveness': 'الاستغفار',
  'Hajj and Umrah': 'الحج والعمرة',
  'All chapters (132)': 'جميع الأبواب (132)',
  'All chapters': 'جميع الأبواب',
  'The complete Hisn al-Muslim': 'حصن المسلم كاملاً',
  'Morning and evening adhkar come from the same chapter of Hisn al-Muslim.':
      'أذكار الصباح والمساء من باب واحد في حصن المسلم.',
  'Could not load. Check your internet and try again.': 'تعذّر التحميل. تحقق من الإنترنت وحاول مرة أخرى.',
  'Try again': 'حاول مرة أخرى',
  'Source & details': 'المصدر والتفاصيل',
  'Done': 'تم',
};

final _patterns = <(RegExp, String Function(RegExpMatch))>[
  (RegExp(r'^Continue: (.*), ayah (\d+)$'), (x) => 'متابعة: ${x[1]}، الآية ${x[2]}'),
  (RegExp(r'^Saved your place: ayah (\d+)$'), (x) => 'تم حفظ موضعك: الآية ${x[1]}'),
  (RegExp(r'^([^\n]*), ayah (\d+)$'), (x) => '${x[1]}، الآية ${x[2]}'),
  (RegExp(r'^(\d+) ayahs$'), (x) => '${x[1]} آية'),
  (RegExp(r'^Downloading (\S+) \.\.\.$'), (x) => 'جارٍ تحميل ${x[1]} ...'),
  (RegExp(r'^at (\d{1,2}:\d{2})$'), (x) => 'الساعة ${x[1]}'),
  (RegExp(r'^Sunrise (\d{1,2}:\d{2})$'), (x) => 'الشروق ${x[1]}'),
  (RegExp(r'^Qibla (\d+)°$'), (x) => 'القبلة ${x[1]}°'),
  (RegExp(r'^(\d+) km to Makkah$'), (x) => '${x[1]} كم إلى مكة'),
  (RegExp(r'^Count  (\d+) / (\d+)$'), (x) => 'عدّ  ${x[1]} / ${x[2]}'),
  (RegExp(r'^Source: (.*)$', dotAll: true), (x) => 'المصدر: ${x[1]}'),
  (RegExp(r'^Reward: (.*)$', dotAll: true), (x) => 'الفضل: ${x[1]}'),
];

String tr(String s) {
  if (!arabicUi.value) return s;
  final hit = _ar[s];
  if (hit != null) return hit;
  if (s.length > 200) return s;
  for (final p in _patterns) {
    final mt = p.$1.firstMatch(s);
    if (mt != null) return p.$2(mt);
  }
  return s;
}

/// Same as Flutter's Text, but translates its content when the app is in Arabic.
class Text extends mat.StatelessWidget {
  final String data;
  final mat.TextStyle? style;
  final mat.TextAlign? textAlign;
  final mat.TextDirection? textDirection;
  final int? maxLines;
  final mat.TextOverflow? overflow;

  const Text(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.textDirection,
    this.maxLines,
    this.overflow,
  });

  @override
  mat.Widget build(mat.BuildContext context) => mat.Text(
        tr(data),
        style: style,
        textAlign: textAlign,
        textDirection: textDirection,
        maxLines: maxLines,
        overflow: overflow,
      );
}
