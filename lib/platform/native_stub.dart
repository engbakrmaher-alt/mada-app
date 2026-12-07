import 'dart:typed_data';

// الأندرويد وiOS: نستخدم مكتبة flutter_tts المعتادة.
bool get useNativeVoice => false;
bool get isWindowsDesktop => false;
Future<void> nativeSay(String text, double speed, bool slow, String culture) async {}
void nativeStop() {}


/// التذكير اليومي غير متاح هنا
Future<String?> scheduleDailyReminder(int hour, int minute, String title, String body) async => 'unsupported';
Future<void> cancelDailyReminder() async {}

Future<String?> saveOrShare(Uint8List bytes, String name, String mime) async => 'الحفظ غير متاح هنا';
