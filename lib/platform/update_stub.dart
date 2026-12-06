// المتصفح ومنصات أخرى: لا يوجد تثبيت داخلي، فنفتح صفحة الإصدار
String get updatePlatform => 'web';
Future<String?> installUpdate(String url, void Function(double) onProgress) async => 'open';
String get dartVersion => '';
Future<void> windowsExeMigration() async {}
