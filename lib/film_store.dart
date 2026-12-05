import 'package:video_player/video_player.dart';

import 'platform/films_stub.dart'
    if (dart.library.io) 'platform/films_io.dart'
    if (dart.library.js_interop) 'platform/films_stub.dart';
import 'updater.dart' show updateRepo;
import 'video_stories.dart';

// =====================================================================
// 🎬 الأفلام عند الطلب: لا تُحمل داخل التطبيق (فيصغر حجمه وتسرع تحديثاته)،
// بل تُشغَّل من مستودع GitHub، ويمكن تنزيلها للمشاهدة بلا إنترنت.
// =====================================================================
class FilmStore {
  static const base = 'https://raw.githubusercontent.com/$updateRepo/main/films';

  static Future<void> init() => filmsInit();
  static bool get canSave => filmsCanSave;

  static String fileOf(VideoStory s) => s.video.split('/').last;
  static String urlOf(VideoStory s) => '$base/${fileOf(s)}';

  static bool saved(VideoStory s) => filmSaved(fileOf(s));
  static VideoPlayerController controller(VideoStory s) => filmController(fileOf(s), urlOf(s));
  static Future<String?> save(VideoStory s, void Function(double) onProgress) => saveFilm(fileOf(s), urlOf(s), onProgress);
  static Future<void> remove(VideoStory s) => deleteFilm(fileOf(s));

  static int get savedCount => videoStories.where(saved).length;
  static String get savedSize {
    final mb = savedFilmsBytes() / (1024 * 1024);
    return mb < 1 ? '٠' : mb.toStringAsFixed(0);
  }
}
