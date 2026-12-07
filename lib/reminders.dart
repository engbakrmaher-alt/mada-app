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

/// يطبّق إعداد التذكير: يجدوله أو يلغيه.
/// يرجع null عند النجاح، أو رسالة واضحة بالعربية تشرح ما يجب فعله.
Future<String?> applyReminder(AppSettings st) async {
  if (!st.reminder) {
    await native.cancelDailyReminder();
    return null;
  }
  final body = switch (st.reminderKind) {
    'words' => 'كلماتك في انتظار المراجعة؛ دقيقتان تثبّتانها.',
    'speak' => 'سُهيل جاهز لمحادثة قصيرة معك الآن.',
    'listen' => 'تمرين استماع قصير يقوّي أذنك.',
    'film' => 'فيلم قصير جديد ينتظرك في قسم القصص.',
    _ => 'جلستك اليومية ${st.sessionMinutes} دقيقة فقط. لا تكسر سلسلتك!',
  };
  final r = await native.scheduleDailyReminder(st.reminderHour, st.reminderMinute, 'حان وقت مدى ✨', body);
  return reminderMessage(r);
}

/// تحويل سبب الفشل إلى رسالة مفهومة
String? reminderMessage(String? r) {
  if (r == null) return null;
  if (r == 'unsupported') return 'التذكير بالإشعارات يعمل على الهاتف. على الكمبيوتر سيذكّرك مدى عند فتحه.';
  if (r == 'denied') return 'الإشعارات مقفلة لمدى. افتح إعدادات الهاتف ← التطبيقات ← مدى ← الإشعارات وفعّلها، ثم احفظ مرة أخرى.';
  return 'تعذّر ضبط التذكير الآن، حاول مرة أخرى. (${r.replaceFirst('error:', '')})';
}
