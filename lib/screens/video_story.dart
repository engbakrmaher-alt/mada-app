import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../ai.dart';
import '../diff.dart';
import '../film_store.dart';
import '../prompts.dart';
import '../state.dart';
import '../theme.dart';
import '../video_stories.dart';
import '../voice.dart';
import '../widgets.dart';
import 'notes.dart';

// =====================================================================
// 🎞️ مشغّل الأفلام القصيرة: الفيلم يعمل بصوته الأصلي منخفضًا، والراوي يحكي
// القصة التعليمية فوقه في توقيت كل مشهد، والترجمة تظهر كلمة كلمة.
// =====================================================================

class VideoStoryScreen extends StatefulWidget {
  final VideoStory story;
  const VideoStoryScreen({super.key, required this.story});
  @override
  State<VideoStoryScreen> createState() => _VideoStoryScreenState();
}

class _VideoStoryScreenState extends State<VideoStoryScreen> {
  // 🔲 ملء الشاشة: زر تكبير وزر تصغير كما في برامج الميديا
  bool full = false, chrome = true;
  Timer? _hide;

  Future<void> _setFull(bool v) async {
    setState(() {
      full = v;
      chrome = true;
    });
    _autoHide();
    try {
      if (v) {
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
        final ar = ready ? c.value.aspectRatio : 16 / 9;
        if (ar > 1.05) await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
      } else {
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
        await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
      }
    } catch (_) {}
  }

  void _autoHide() {
    _hide?.cancel();
    if (!full) return;
    _hide = Timer(const Duration(seconds: 3), () {
      if (mounted && full && c.value.isPlaying) setState(() => chrome = false);
    });
  }

  late final VideoPlayerController c = FilmStore.controller(widget.story);
  bool ready = false, started = false, narrator = true, subs = true, arabic = true, quizOpen = false;
  bool blind = false; // وضع «اختبر سمعك»: بلا ترجمة حتى تطلبها
  int reveals = 0; // كم مرة طلب النص في وضع الاختبار
  int revealedSeg = -9; // اللقطة التي أُظهر نصها
  int lastSeg = -1; // آخر لقطة مرّت (لزر «أعد الجملة»)
  String? error;
  int cur = -1; // اللقطة الحالية
  int word = 0;
  int _speakToken = 0;
  Timer? _words;
  final picks = <int, int>{};
  double? _dl; // تقدّم تنزيل الفيلم

  Future<void> _download() async {
    if (_dl != null) return;
    if (FilmStore.saved(widget.story)) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(
          title: const Tx('حذف النسخة المحفوظة؟'),
          content: const Tx('سيُشغَّل الفيلم من الإنترنت بعد ذلك.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d, false), child: const Tx('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(d, true), child: const Tx('احذف')),
          ],
        ),
      );
      if (ok == true) await FilmStore.remove(widget.story);
      if (mounted) setState(() {});
      return;
    }
    setState(() => _dl = 0);
    final err = await FilmStore.save(widget.story, (p) {
      if (mounted) setState(() => _dl = p);
    });
    if (!mounted) return;
    setState(() => _dl = null);
    snack(context, err ?? 'حُفظ الفيلم، وستشاهده بلا إنترنت ✓');
  }

  final _askedChecks = <int>{}; // أسئلة الوقفات التي سُئلت
  bool _checking = false;

  /// وقفتان داخل الفيلم: بعد ثلثه وبعد ثلثيه، مع سؤال عمّا سبق
  List<double> get _checks {
    final q = widget.story.quiz;
    if (q.length < 2 || segs.length < 6) return const [];
    return [segs[(segs.length / 3).round()].t.toDouble(), segs[(segs.length * 2 / 3).round()].t.toDouble()];
  }

  static const _base = 1.0, _duck = 0.18;

  @override
  void initState() {
    super.initState();
    c.initialize().timeout(const Duration(seconds: 20)).then((_) {
      if (!mounted) return;
      // رابط غير موجود قد «يفتح» فيلمًا فارغًا بلا مدة: نعامله كخطأ
      if (c.value.duration <= Duration.zero) throw 'empty';
      c.addListener(_tick);
      setState(() => ready = true);
    }).catchError((Object e) {
      if (mounted) {
        setState(() => error = FilmStore.saved(widget.story)
            ? 'تعذّر تشغيل الفيلم على هذا الجهاز.'
            : 'تعذّر تحميل الفيلم. الأفلام تُشغَّل من مستودع التطبيق على GitHub، فتأكد من الإنترنت، أو نزّل الأفلام من «الإعدادات ← بلا إنترنت».');
      }
    });
  }

  @override
  void dispose() {
    _hide?.cancel();
    if (full) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    }
    _speakToken++;
    _words?.cancel();
    Voice.I.stopSpeaking();
    c.removeListener(_tick);
    c.dispose();
    super.dispose();
  }

  List<VSeg> get segs => widget.story.segs;

  void _tick() {
    if (!mounted) return;
    final v = c.value;
    final sec = v.position.inMilliseconds / 1000;
    var idx = -1;
    for (var k = 0; k < segs.length; k++) {
      if (segs[k].t <= sec) idx = k;
    }
    // وقفة سؤال سريع داخل الفيلم
    if (v.isPlaying && !_checking) {
      final ch = _checks;
      for (var k = 0; k < ch.length; k++) {
        if (!_askedChecks.contains(k) && sec >= ch[k] && sec < ch[k] + 3) {
          _askedChecks.add(k);
          _askCheckpoint(k);
          break;
        }
      }
    }
    // اللقطة لا تبقى ظاهرة طويلًا بعد انتهائها
    if (idx >= 0 && sec - segs[idx].t > 14) idx = -1;
    if (idx != cur) {
      cur = idx;
      if (idx >= 0) lastSeg = idx;
      word = 0;
      if (idx >= 0 && v.isPlaying) _narrate(idx);
    }
    if (v.isInitialized && v.duration > Duration.zero && v.position >= v.duration - const Duration(milliseconds: 300) && !quizOpen) {
      quizOpen = true;
      AppScope.read(context).addXp(10);
    }
    setState(() {});
  }

  Future<void> _askCheckpoint(int k) async {
    _checking = true;
    c.pause();
    _speakToken++;
    Voice.I.stopSpeaking();
    c.setVolume(_base);
    final q = widget.story.quiz[k];
    int? pick;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dc) => StatefulBuilder(
        builder: (dc, set) => AlertDialog(
          icon: const Icon(Icons.pause_circle_rounded, color: MC.coral, size: 36),
          title: const Tx('وقفة سريعة'),
          content: SizedBox(
            width: 420,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              En(q.q, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              for (var o = 0; o < q.options.length; o++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      alignment: AlignmentDirectional.centerStart,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      backgroundColor: pick == null
                          ? null
                          : o == q.answer
                              ? MC.teal.withValues(alpha: 0.15)
                              : o == pick
                                  ? MC.bad.withValues(alpha: 0.12)
                                  : null,
                    ),
                    onPressed: pick != null
                        ? null
                        : () {
                            set(() => pick = o);
                            if (o == q.answer) AppScope.read(context).addXp(2);
                          },
                    child: En(q.options[o], style: const TextStyle(fontSize: 16)),
                  ),
                ),
              if (pick != null) ...[
                const SizedBox(height: 6),
                Tx(pick == q.answer ? 'إجابة صحيحة! +٢ نقطة' : 'ليست هذه.', style: TextStyle(fontWeight: FontWeight.w800, color: pick == q.answer ? MC.teal : MC.bad)),
                if (q.why.isNotEmpty) Text(q.why, style: const TextStyle(color: MC.muted, height: 1.5)),
              ],
            ]),
          ),
          actions: [
            FilledButton.icon(
              onPressed: pick == null ? null : () => Navigator.pop(dc),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Tx('أكمل الفيلم'),
            ),
          ],
        ),
      ),
    );
    _checking = false;
    if (mounted) {
      c.play();
      if (cur >= 0) _narrate(cur);
    }
  }

  Future<void> _narrate(int idx) async {
    final my = ++_speakToken;
    _words?.cancel();
    final n = segs[idx].en.split(RegExp(r'\s+')).length;
    _words = Timer.periodic(Duration(milliseconds: (400 / Voice.I.speedFactor).round()), (t) {
      if (!mounted || my != _speakToken) return t.cancel();
      if (word < n - 1) setState(() => word++);
    });
    if (!narrator) {
      return;
    }
    await Voice.I.stopSpeaking();
    c.setVolume(_duck);
    await Voice.I.say(segs[idx].en);
    if (!mounted || my != _speakToken) return;
    _words?.cancel();
    setState(() => word = n);
    c.setVolume(_base);
  }

  void _toggle() {
    if (!started) {
      setState(() => started = true);
      c.play();
      return;
    }
    if (c.value.isPlaying) {
      c.pause();
      _speakToken++;
      Voice.I.stopSpeaking();
      c.setVolume(_base);
    } else {
      c.play();
      if (cur >= 0) _narrate(cur);
    }
  }

  void _seek(int seconds) {
    _speakToken++;
    Voice.I.stopSpeaking();
    c.setVolume(_base);
    cur = -2; // يجبر إعادة السرد عند الوصول
    c.seekTo(Duration(seconds: seconds < 0 ? 0 : seconds));
    if (!started) {
      started = true;
      c.play();
    }
  }

  /// قلّد الجملة: يسمعها المتعلّم ثم يقولها، ونقارن نطقه بالنموذج كلمة بكلمة
  Future<void> _shadow() async {
    final k = cur >= 0 ? cur : lastSeg;
    if (k < 0) {
      snack(context, 'شغّل الفيلم أولًا حتى تظهر جملة.');
      return;
    }
    if (c.value.isPlaying) _toggle();
    final seg = segs[k];
    String heard = '';
    DiffResult? res;
    bool rec = false, tried = false;
    final s = AppScope.read(context);
    await showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF12172E),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
        Future<void> record() async {
          if (rec) {
            await Voice.I.stopListening();
            set(() => rec = false);
            return;
          }
          final ok = await Voice.I.listen(
            onText: (t, done) {
              set(() {
                heard = t;
                if (done) {
                  rec = false;
                  res = compareText(seg.en, heard);
                  s.logSkill('speak', res!.percent, 'shadow');
                }
              });
            },
            onStop: () => set(() {
              rec = false;
              if (heard.isNotEmpty) res = compareText(seg.en, heard);
            }),
            pauseFor: const Duration(seconds: 3),
          );
          set(() {
            tried = true;
            rec = ok;
          });
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Tx('قلّد الجملة', style: display(18, color: Colors.white, weight: FontWeight.w800)),
              const Tx('استمع، ثم قلها بالإيقاع نفسه. سنقارن كلامك بالنموذج.', style: TextStyle(color: MC.rim, fontSize: 12.5)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: const Color(0xFF1D2447), borderRadius: BorderRadius.circular(18)),
                child: res == null
                    ? Text(seg.en, textDirection: TextDirection.ltr, style: enText(17, color: Colors.white, weight: FontWeight.w600))
                    : Directionality(
                        textDirection: TextDirection.ltr,
                        child: Wrap(spacing: 5, runSpacing: 4, children: [
                          for (final w in res!.target)
                            Text(w.$1, style: enText(17, color: w.$2 ? MC.mint : MC.coralLight, weight: FontWeight.w700)),
                        ]),
                      ),
              ),
              if (heard.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('سمعتُ: $heard', textDirection: TextDirection.ltr, style: enText(13, color: Colors.white60)),
                ),
              if (res != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    res!.percent >= 85 ? 'ممتاز! ${res!.percent}% مطابق.' : 'نطقت ${res!.percent}% بوضوح. الكلمات الحمراء تحتاج تكرارًا.',
                    style: display(15, color: res!.percent >= 85 ? MC.mint : MC.goldLight),
                  ),
                ),
              if (tried && !rec && heard.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Tx('الميكروفون غير متاح هنا (على ويندوز مثلًا). جرّب على الهاتف.', style: TextStyle(color: MC.coralLight)),
                ),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                    onPressed: () => Voice.I.say(seg.en, slow: true),
                    icon: const Icon(Icons.volume_up_rounded),
                    label: const Tx('استمع'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: rec ? MC.bad : MC.coral),
                    onPressed: record,
                    icon: Icon(rec ? Icons.stop_rounded : Icons.mic_rounded),
                    label: Text(rec ? 'إيقاف' : (res == null ? 'قلها الآن' : 'حاول مجددًا')),
                  ),
                ),
              ]),
            ]),
          ),
        );
      }),
    );
    await Voice.I.stopListening();
  }

  /// أعد الجملة الحالية (أو الأخيرة) دون إعادة الفيلم كله
  void _replaySentence() {
    final k = cur >= 0 ? cur : lastSeg;
    if (k < 0) return;
    _seek(segs[k].t);
  }

  /// الكلمة من قائمة كلمات الفيلم إن وُجدت
  (String, String)? _vocabFor(String w) {
    final x = w.toLowerCase();
    if (x.length < 3) return null;
    for (final v in widget.story.vocab) {
      final first = v.$1.toLowerCase().split(' ').first;
      if (x == first || (x.startsWith(first) && x.length - first.length <= 3)) return v;
    }
    return null;
  }

  /// الكلمة جديدة إن كانت من كلمات الفيلم ولم يحفظها المتعلّم بعد
  bool _isNew(String w, AppState s) {
    final v = _vocabFor(w);
    if (v == null) return false;
    return !s.words.any((x) => x.word.toLowerCase() == v.$1.toLowerCase());
  }

  /// النقر على كلمة: يوقف الفيلم ويعرض معناها ونطقها ومثالًا
  Future<void> _wordTap(String raw, String sentence) async {
    final w = raw.replaceAll(RegExp(r"[^A-Za-z'\-]"), '');
    if (w.isEmpty) return;
    if (c.value.isPlaying) _toggle();
    Voice.I.say(w);
    final s = AppScope.read(context);
    final known = _vocabFor(w);
    final key = 'fw:${w.toLowerCase()}|$sentence';
    Future<Map> load() async {
      if (s.cache[key] != null) {
        try {
          return jsonDecode(s.cache[key]!) as Map;
        } catch (_) {}
      }
      final r = await AiService(s.settings).askJson(Prompts.filmWord(w, sentence), quick: true);
      if (r is! Map) throw AiError('وصل الرد بشكل غير متوقع.');
      s.putCache(key, jsonEncode(r));
      return r;
    }

    await showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF12172E),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: FutureBuilder<Map>(
            future: known != null && s.settings.claudeKey.isEmpty && s.settings.geminiKey.isEmpty
                ? Future.value({'word': known.$1, 'ar': known.$2})
                : load(),
            builder: (ctx, snap) {
              final m = snap.data ?? (known != null ? {'word': known.$1, 'ar': known.$2} : null);
              return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(
                    child: Text('${m?['base'] ?? m?['word'] ?? w}',
                        textDirection: TextDirection.ltr, style: enText(26, color: Colors.white, weight: FontWeight.w800)),
                  ),
                  IconButton(tooltip: 'استمع', 
                    onPressed: () => Voice.I.say('${m?['base'] ?? w}'),
                    style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.1)),
                    icon: const Icon(Icons.volume_up_rounded, color: MC.goldLight),
                  ),
                ]),
                if ('${m?['pos'] ?? ''}'.isNotEmpty)
                  Text('${m!['pos']}', textDirection: TextDirection.ltr, style: enText(13, color: MC.rim)),
                const SizedBox(height: 8),
                if (m != null && '${m['ar'] ?? ''}'.isNotEmpty)
                  Text('${m['ar']}', style: display(20, color: MC.goldPale, weight: FontWeight.w700)),
                if (snap.connectionState == ConnectionState.waiting)
                  const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator(color: MC.goldLight)))
                else if (snap.hasError && m == null)
                  Text(errText(snap.error!), style: const TextStyle(color: MC.coralLight)),
                if (m != null && '${m['example'] ?? ''}'.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: const Color(0xFF1D2447), borderRadius: BorderRadius.circular(16)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text('${m['example']}', textDirection: TextDirection.ltr, style: enText(15, color: Colors.white)),
                      Text('${m['example_ar'] ?? ''}', style: const TextStyle(color: Colors.white54, fontSize: 13)),
                    ]),
                  ),
                ],
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: MC.coral),
                  onPressed: m == null
                      ? null
                      : () {
                          s.addWords([
                            Word(word: '${m['base'] ?? m['word'] ?? w}', ar: '${m['ar'] ?? ''}', example: '${m['example'] ?? sentence}', date: dayKey())
                          ]);
                          Navigator.pop(ctx);
                          snack(context, 'حُفظت في «كلماتي» للمراجعة');
                        },
                  icon: const Icon(Icons.bookmark_add_rounded),
                  label: const Tx('احفظها في كلماتي'),
                ),
              ]);
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.story;
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    if (full) return _fullScreen();
    final player = _player();
    final side = _side();
    return Scaffold(
      backgroundColor: const Color(0xFF05091A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF05091A),
        surfaceTintColor: Colors.transparent,
        foregroundColor: Colors.white,
        actions: [NoteButton('فيلم: ${st.title}', color: Colors.white)],
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(st.title, textDirection: TextDirection.ltr, style: enText(16, color: Colors.white, weight: FontWeight.w700)),
          Text('${st.titleAr} · ${st.credit}', style: const TextStyle(color: MC.rim, fontSize: 11.5)),
        ]),
      ),
      body: wide
          ? Padding(
              padding: const EdgeInsets.all(18),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(flex: 3, child: SingleChildScrollView(child: player)),
                const SizedBox(width: 18),
                Expanded(flex: 2, child: SingleChildScrollView(child: side)),
              ]),
            )
          : ListView(padding: const EdgeInsets.fromLTRB(12, 4, 12, 30), children: [player, const SizedBox(height: 14), side]),
    );
  }

  Widget _player() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: _screen(),
      ),
      ..._belowScreen(),
    ]);
  }

  /// الشاشة نفسها (الفيديو والترجمة وزر البدء) تُستعمل في الوضعين
  Widget _screen({bool inFull = false}) {
    final v = c.value;
    final shot = cur >= 0 && cur < segs.length ? segs[cur] : null;
    return AspectRatio(
          aspectRatio: ready ? v.aspectRatio : 16 / 9,
          child: Stack(fit: StackFit.expand, children: [
            KeepColors(child: ready ? VideoPlayer(c) : Image.asset(widget.story.cover, fit: BoxFit.cover)),
            if (error != null)
              Container(
                color: Colors.black54,
                alignment: Alignment.center,
                padding: const EdgeInsets.all(20),
                child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
              ),
            // الترجمة النصية: كل كلمة قابلة للنقر، والكلمات الجديدة مميّزة بخط ذهبي
            if (shot != null && (blind ? revealedSeg == cur : subs))
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: const Color(0xCC05091A), borderRadius: BorderRadius.circular(12)),
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Wrap(alignment: WrapAlignment.center, children: [
                        for (final (k, w) in shot.en.split(RegExp(r'\s+')).indexed)
                          GestureDetector(
                            onTap: () => _wordTap(w, shot.en),
                            child: MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 2.5, vertical: 1),
                                child: Text(
                                  w,
                                  style: enText(15.5,
                                          color: k < word
                                              ? Colors.white
                                              : (k == word ? MC.goldLight : Colors.white.withValues(alpha: 0.5)),
                                          weight: _vocabFor(w) != null ? FontWeight.w800 : FontWeight.w500,
                                          height: 1.4)
                                      .copyWith(
                                    decoration: _isNew(w, AppScope.of(context)) ? TextDecoration.underline : null,
                                    decorationColor: MC.goldLight,
                                    decorationThickness: 2,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ]),
                    ),
                  ),
                  if (arabic && !blind)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: const Color(0xAA05091A), borderRadius: BorderRadius.circular(10)),
                      child: Text(shot.ar, textAlign: TextAlign.center, style: const TextStyle(color: MC.goldPale, fontSize: 13)),
                    ),
                ]),
              ),
            // وضع الاختبار: زر لإظهار نص اللقطة عند الحاجة
            if (blind && shot != null && revealedSeg != cur)
              Positioned(
                bottom: 12,
                left: 0,
                right: 0,
                child: Center(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xCC05091A)),
                    onPressed: () => setState(() {
                      revealedSeg = cur;
                      reveals++;
                    }),
                    icon: const Icon(Icons.visibility_rounded, size: 18),
                    label: const Tx('لم أفهم، أظهر النص'),
                  ),
                ),
              ),
            // زر البدء
            if (!started && error == null)
              GestureDetector(
                onTap: ready ? _toggle : null,
                child: Container(
                  color: Colors.black38,
                  alignment: Alignment.center,
                  child: Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: MG.royal,
                      boxShadow: [BoxShadow(color: MC.teal.withValues(alpha: 0.6), blurRadius: 30)],
                    ),
                    child: ready
                        ? const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 46)
                        : const Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5)),
                  ),
                ),
              ),
            // زر ملء الشاشة / التصغير
            if (started || inFull)
              Positioned(
                top: 8,
                right: 8,
                child: Material(
                  color: const Color(0x8805091A),
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip: inFull ? 'تصغير' : 'ملء الشاشة',
                    color: Colors.white,
                    onPressed: () => _setFull(!inFull),
                    icon: Icon(inFull ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded),
                  ),
                ),
              ),
          ]),
        );
  }

  List<Widget> _belowScreen() {
    final v = c.value;
    return [
      const SizedBox(height: 10),
      if (ready)
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(children: [
            Text(mmss(v.position.inSeconds), style: enText(12, color: Colors.white70)),
            const SizedBox(width: 8),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: VideoProgressIndicator(
                  c,
                  allowScrubbing: true,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  colors: const VideoProgressColors(playedColor: MC.sea, bufferedColor: Colors.white24, backgroundColor: Colors.white12),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(mmss(v.duration.inSeconds), style: enText(12, color: Colors.white70)),
          ]),
        ),
      const SizedBox(height: 8),
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _ctl(Icons.replay_10_rounded, () => _seek(v.position.inSeconds - 10)),
          const SizedBox(width: 6),
          Tooltip(message: 'أعد الجملة', child: _ctl(Icons.replay_rounded, _replaySentence)),
          const SizedBox(width: 6),
          Tooltip(message: 'قلّد الجملة', child: _ctl(Icons.record_voice_over_rounded, _shadow)),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: ready ? _toggle : null,
            child: Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(shape: BoxShape.circle, gradient: MG.royal, boxShadow: [BoxShadow(color: MC.teal.withValues(alpha: 0.5), blurRadius: 20)]),
              child: Icon(v.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white, size: 36),
            ),
          ),
          const SizedBox(width: 10),
          _ctl(Icons.forward_10_rounded, () => _seek(v.position.inSeconds + 10)),
        ]),
      ),
      const SizedBox(height: 10),
      Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
        _toggleChip(Icons.record_voice_over_rounded, 'الراوي', narrator, () {
          setState(() => narrator = !narrator);
          if (!narrator) {
            _speakToken++;
            Voice.I.stopSpeaking();
            c.setVolume(_base);
          }
        }),
        _toggleChip(Icons.closed_caption_rounded, 'الترجمة الإنجليزية', subs, () => setState(() => subs = !subs)),
        _toggleChip(Icons.translate_rounded, 'العربية', arabic, () => setState(() => arabic = !arabic)),
        _toggleChip(Icons.hearing_rounded, 'اختبر سمعك', blind, () => setState(() {
              blind = !blind;
              reveals = 0;
              revealedSeg = -9;
            })),
        if (FilmStore.canSave)
          _toggleChip(
            _dl != null ? Icons.downloading_rounded : (FilmStore.saved(widget.story) ? Icons.download_done_rounded : Icons.download_rounded),
            _dl != null ? 'جارٍ التنزيل ${(_dl! * 100).round()}٪' : (FilmStore.saved(widget.story) ? 'محفوظ بلا إنترنت' : 'نزّله للمشاهدة بلا إنترنت'),
            FilmStore.saved(widget.story),
            _download,
          ),
      ]),
      const SizedBox(height: 6),
      Text(
        blind
            ? 'وضع الاختبار: لا ترجمة. اطلب النص عند الحاجة فقط · طلبته $reveals ${reveals == 1 ? 'مرة' : 'مرات'}'
            : 'انقر أي كلمة في الترجمة لترى معناها · الكلمات الجديدة تحتها خط ذهبي',
        textAlign: TextAlign.center,
        style: const TextStyle(color: MC.rim, fontSize: 12),
      ),
    ];
  }

  /// وضع ملء الشاشة: الفيديو وحده على خلفية سوداء، والأزرار تختفي بعد ٣ ثوانٍ
  Widget _fullScreen() {
    final v = c.value;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _setFull(false);
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            setState(() => chrome = !chrome);
            _autoHide();
          },
          child: Stack(children: [
            Center(child: _screen(inFull: true)),
            if (chrome && ready)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 14),
                  decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Color(0xCC000000), Colors.transparent])),
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(children: [
                      IconButton(
                        color: Colors.white,
                        iconSize: 34,
                        onPressed: () {
                          _toggle();
                          _autoHide();
                        },
                        icon: Icon(v.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                      ),
                      IconButton(color: Colors.white, onPressed: () => _seek(v.position.inSeconds - 10), icon: const Icon(Icons.replay_10_rounded)),
                      Text(mmss(v.position.inSeconds), style: enText(12, color: Colors.white70)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: VideoProgressIndicator(
                          c,
                          allowScrubbing: true,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          colors: const VideoProgressColors(playedColor: MC.sea, bufferedColor: Colors.white24, backgroundColor: Colors.white12),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(mmss(v.duration.inSeconds), style: enText(12, color: Colors.white70)),
                      IconButton(color: Colors.white, onPressed: () => _seek(v.position.inSeconds + 10), icon: const Icon(Icons.forward_10_rounded)),
                      IconButton(
                        color: Colors.white,
                        tooltip: 'تصغير',
                        onPressed: () => _setFull(false),
                        icon: const Icon(Icons.fullscreen_exit_rounded),
                      ),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _ctl(IconData i, VoidCallback on) => IconButton(
        onPressed: ready ? on : null,
        style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.08)),
        icon: Icon(i, color: Colors.white, size: 26),
      );

  Widget _toggleChip(IconData i, String t, bool on, VoidCallback tap) => InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: tap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: on ? MC.teal.withValues(alpha: 0.35) : Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: on ? MC.sea : Colors.white24),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(i, size: 16, color: on ? Colors.white : Colors.white54),
            const SizedBox(width: 6),
            Text(t, style: TextStyle(color: on ? Colors.white : Colors.white54, fontSize: 12.5)),
          ]),
        ),
      );

  Widget _box(String title, IconData icon, List<Widget> children) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: const Color(0xFF12172E), borderRadius: BorderRadius.circular(22)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icon(icon, color: MC.goldLight, size: 19),
            const SizedBox(width: 8),
            Text(title, style: display(16, color: Colors.white)),
          ]),
          const SizedBox(height: 10),
          ...children,
        ]),
      );

  Widget _side() {
    final st = widget.story;
    final s = AppScope.of(context);
    final correct = [for (final (i, q) in st.quiz.indexed) if (picks[i] == q.answer) i].length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _box('كلمات القصة', Icons.style_rounded, [
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final v in st.vocab)
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Voice.I.say(v.$1),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: const Color(0xFF1D2447), borderRadius: BorderRadius.circular(12)),
                child: Text.rich(TextSpan(children: [
                  TextSpan(text: v.$1, style: enText(14, color: Colors.white, weight: FontWeight.w700)),
                  TextSpan(text: '  ${v.$2}', style: const TextStyle(color: MC.rim, fontSize: 12.5)),
                ])),
              ),
            ),
        ]),
        const SizedBox(height: 10),
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: MC.goldLight),
          onPressed: () {
            s.addWords([for (final v in st.vocab) Word(word: v.$1, ar: v.$2, example: '', date: dayKey())]);
            snack(context, 'حُفظت ${st.vocab.length} كلمات في «كلماتي»');
          },
          icon: const Icon(Icons.bookmark_add_rounded),
          label: const Tx('احفظ الكلمات للمراجعة'),
        ),
      ]),
      _box('نص القصة', Icons.subject_rounded, [
        for (final (k, seg) in segs.indexed)
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _seek(seg.t),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: k == cur ? MC.teal.withValues(alpha: 0.25) : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(mmss(seg.t), style: enText(11.5, color: MC.rim)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(seg.en, textDirection: TextDirection.ltr, style: enText(14, color: Colors.white, height: 1.4)),
                    if (arabic) Text(seg.ar, style: const TextStyle(color: Colors.white54, fontSize: 12.5)),
                  ]),
                ),
              ]),
            ),
          ),
      ]),
      _box('اختبر فهمك', Icons.quiz_rounded, [
        for (final (i, q) in st.quiz.indexed) ...[
          Text('${i + 1}. ${q.q}', textDirection: TextDirection.ltr, style: enText(14.5, color: Colors.white, weight: FontWeight.w600)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final (k, o) in q.options.indexed)
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: picks.containsKey(i)
                    ? null
                    : () {
                        setState(() => picks[i] = k);
                        if (k == q.answer) {
                          s.addXp(3);
                        } else {
                          s.addMistake('listen', '${q.q} → $o', q.options[q.answer], q.why);
                        }
                        if (picks.length == st.quiz.length) {
                          s.track('film');
                          s.addHistory('film', '${picks.entries.where((e) => st.quiz[e.key].answer == e.value).length}/${st.quiz.length}');
                        }
                      },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: !picks.containsKey(i)
                        ? const Color(0xFF1D2447)
                        : (k == q.answer ? MC.mint : (picks[i] == k ? MC.coral : const Color(0xFF1D2447))),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(o, textDirection: TextDirection.ltr, style: enText(13.5, color: Colors.white)),
                ),
              ),
          ]),
          if (picks.containsKey(i)) Padding(padding: const EdgeInsets.only(top: 4), child: Text(q.why, style: const TextStyle(color: MC.rim, fontSize: 12.5))),
          const SizedBox(height: 12),
        ],
        if (picks.length == st.quiz.length)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(gradient: MG.gold, borderRadius: BorderRadius.circular(14)),
            child: Text('نتيجتك $correct من ${st.quiz.length}', textAlign: TextAlign.center, style: display(16, color: MC.night)),
          ),
      ]),
    ]);
  }
}
