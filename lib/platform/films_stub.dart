import 'package:video_player/video_player.dart';

// المتصفح: الأفلام تُشغَّل من الإنترنت مباشرة
Future<void> filmsInit() async {}
bool get filmsCanSave => false;
bool filmSaved(String name) => false;
VideoPlayerController filmController(String name, String url) => VideoPlayerController.networkUrl(Uri.parse(url));
Future<String?> saveFilm(String name, String url, void Function(double) onProgress) async => 'غير متاح في المتصفح';
Future<void> deleteFilm(String name) async {}
int savedFilmsBytes() => 0;
