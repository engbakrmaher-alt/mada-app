import 'platform/native_stub.dart'
    if (dart.library.io) 'platform/native_io.dart'
    if (dart.library.js_interop) 'platform/native_web.dart' as native;
import 'state.dart';

// =====================================================================
// ⏰ التذكير اليومي حسب الوقت والنشاط المفضّل (من الإعدادات)
// =====================================================================

const reminderKinds = [
  ('any', 'أي نشاط'),
  ('words', 'مراجعة الكلمات'),
  ('speak', 'محادثة'),
  ('listen', 'استماع'),
  ('film', 'فيلم قصير'),
];

/// يطبّق إعداد التذكير: يجدوله أو يلغيه. يرجع false إن لم يتح الجهاز ذلك.
Future<bool> applyReminder(AppSettings st) async {
  if (!st.reminder) {
    await native.cancelDailyReminder();
    return true;
  }
  final body = switch (st.reminderKind) {
    'words' => 'كلماتك في انتظار المراجعة؛ دقيقتان تثبّتانها.',
    'speak' => 'سُهيل جاهز لمحادثة قصيرة معك الآن.',
    'listen' => 'تمرين استماع قصير يقوّي أذنك.',
    'film' => 'فيلم قصير جديد ينتظرك في قسم القصص.',
    _ => 'جلستك اليومية ${st.sessionMinutes} دقيقة فقط. لا تكسر سلسلتك!',
  };
  return native.scheduleDailyReminder(st.reminderHour, st.reminderMinute, 'حان وقت مدى ✨', body);
}
