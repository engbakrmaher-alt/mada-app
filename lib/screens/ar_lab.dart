import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../ai.dart';
import '../exporter.dart';
import '../state.dart';
import '../theme.dart';
import '../three/engine.dart';
import '../three/models.dart';
import '../voice.dart';
import '../widgets.dart';
import 'kids_play.dart' show celebrate;

// =====================================================================
// 📱 الواقع المعزز والعالم الحقيقي
// • «ضعه في غرفتك»: واقع معزز حقيقي عبر Google Scene Viewer على أندرويد
// • باقي الأدوات: الكاميرا الحيّة + المجسّمات + مستشعرات الحركة
// =====================================================================

final _rng = math.Random();
const _modelsBase = 'https://engbakrmaher-alt.github.io/mada-app/models';
bool get isAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

/// يفتح المجسّم في غرفتك الحقيقية (Scene Viewer من Google)
Future<void> openInAR(BuildContext context, String model, String title) async {
  if (!isAndroid) {
    snack(context, 'الواقع المعزز الحقيقي يعمل على هواتف أندرويد التي تدعم ARCore.');
    return;
  }
  final url = Uri.parse('https://arvr.google.com/scene-viewer/1.0?file=${Uri.encodeComponent('$_modelsBase/$model.glb')}&mode=ar_preferred&title=${Uri.encodeComponent(title)}');
  try {
    final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) snack(context, 'تعذّر فتح الواقع المعزز. تأكّد من تثبيت «خدمات Google Play للواقع المعزز».');
  } catch (_) {
    if (context.mounted) snack(context, 'تعذّر فتح الواقع المعزز على هذا الهاتف.');
  }
}

// ------------------------------------------------------------------ خلفية الكاميرا
class CameraBackdrop extends StatefulWidget {
  final Widget child;
  const CameraBackdrop({super.key, required this.child});
  @override
  State<CameraBackdrop> createState() => CameraBackdropState();
}

class CameraBackdropState extends State<CameraBackdrop> with WidgetsBindingObserver {
  CameraController? cam;
  String err = '';
  bool ready = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  Future<void> _init() async {
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) throw Exception('no camera');
      final back = cams.firstWhere((c) => c.lensDirection == CameraLensDirection.back, orElse: () => cams.first);
      final c = CameraController(back, ResolutionPreset.medium, enableAudio: false);
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() {
        cam = c;
        ready = true;
      });
    } catch (_) {
      if (mounted) setState(() => err = 'الكاميرا غير متاحة هنا (أو لم يُسمح بها). سنعرض خلفية بديلة.');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused) {
      cam?.dispose();
      cam = null;
      ready = false;
    } else if (s == AppLifecycleState.resumed && cam == null) {
      _init();
    }
  }

  /// صورة من الكاميرا الآن (لإرسالها للذكاء الاصطناعي)
  Future<Uint8List?> snap() async {
    try {
      if (cam == null || !ready || cam!.value.isTakingPicture) return null;
      final x = await cam!.takePicture();
      return await x.readAsBytes();
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    cam?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        if (ready && cam != null)
          ClipRect(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(width: cam!.value.previewSize?.height ?? 720, height: cam!.value.previewSize?.width ?? 1280, child: CameraPreview(cam!)),
            ),
          )
        else
          Container(
            decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF2A2340), Color(0xFF6A3FD8)])),
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 60),
            child: err.isEmpty ? const CircularProgressIndicator(color: Colors.white) : Padding(padding: const EdgeInsets.all(20), child: Tx(err, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white))),
          ),
        widget.child,
      ]);
}

// ------------------------------------------------------------------ ضعه في غرفتك (AR حقيقي)
const arModels = [
  ('lion', '🦁', 'Lion', 'الأسد'),
  ('elephant', '🐘', 'Elephant', 'الفيل'),
  ('penguin', '🐧', 'Penguin', 'البطريق'),
  ('bear', '🐻', 'Bear', 'الدب'),
  ('teddy', '🧸', 'Teddy bear', 'الدبدوب'),
  ('earth', '🌍', 'Planet Earth', 'كوكب الأرض'),
  ('saturn', '🪐', 'Saturn', 'زحل'),
  ('suhail', '🧑‍🎤', 'Suhail', 'سُهيل'),
];

Scene3 previewScene(String id) {
  final Mesh m = switch (id) {
    'earth' => Mesh.merge([sphere(1.2, const Color(0xFF4FA3F7), seg: 20, rings: 14), sphere(1.22, const Color(0xFF5CC77A), seg: 8, rings: 5, scale: const V3(1, 0.5, 0.6))]),
    'saturn' => Mesh.merge([sphere(1, const Color(0xFFF0D79A), seg: 20, rings: 14), ring(1.3, 2.0, const Color(0xFFE8C98A)).transform(rx: 0.35)]),
    'teddy' => Mesh.merge([
        sphere(0.7, Pal.brown, at: const V3(0, 0.7, 0)),
        sphere(0.5, Pal.brown, at: const V3(0, 1.7, 0)),
        sphere(0.18, Pal.brown, at: const V3(-0.35, 2.1, 0)),
        sphere(0.18, Pal.brown, at: const V3(0.35, 2.1, 0)),
        sphere(0.18, const Color(0xFFE3C29B), at: const V3(0, 1.6, 0.45)),
      ]),
    _ => animalMesh(id),
  };
  if (id == 'suhail') {
    return Scene3(humanParts(looks['suhail']!, labels: false), sky: const [Color(0xFFFFE3F1), Color(0xFFE6E0FF)], ground: const Color(0xFFFFD6E8), groundR: 2, camDist: 9, camHeight: 2.2);
  }
  final space = id == 'earth' || id == 'saturn';
  return Scene3([Part3(id, m, pos: space ? const V3(0, 1.4, 0) : V3.zero, anim: space ? spin(0.5) : breathe(0.02, 2))],
      sky: space ? const [Color(0xFF1B1446), Color(0xFF4B2C8A)] : const [Color(0xFFE6F7FF), Color(0xFFFFF0F6)],
      ground: space ? null : const Color(0xFFDDF3D5),
      groundR: 2.6,
      camDist: 7.5,
      camHeight: 1.3);
}

class ARPlaceScreen extends StatefulWidget {
  const ARPlaceScreen({super.key});
  @override
  State<ARPlaceScreen> createState() => _ARPlaceScreenState();
}

class _ARPlaceScreenState extends State<ARPlaceScreen> {
  int sel = 0;

  @override
  Widget build(BuildContext context) {
    final m = arModels[sel];
    return PageBody(children: [
      SizedBox(
        height: 74,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final (i, x) in arModels.indexed)
            GestureDetector(
              onTap: () {
                setState(() => sel = i);
                Voice.I.say(x.$3);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 66,
                margin: const EdgeInsetsDirectional.only(end: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: sel == i ? const LinearGradient(colors: [Color(0xFF7C5CFF), Color(0xFFFF5FA8)]) : null,
                  color: sel == i ? null : Colors.white,
                ),
                alignment: Alignment.center,
                child: Text(x.$2, style: const TextStyle(fontSize: 34)),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 10),
      Viewer3D(key: ValueKey(sel), scene: previewScene(m.$1), height: 360),
      const SizedBox(height: 8),
      Center(child: En(m.$3, textAlign: TextAlign.center, style: display(24))),
      Center(child: Tx(m.$4, style: const TextStyle(color: MC.coral, fontWeight: FontWeight.w800))),
      const SizedBox(height: 10),
      GradientButton(label: 'شاهده في غرفتك (AR)', icon: Icons.view_in_ar_rounded, onPressed: () => openInAR(context, m.$1, m.$3)),
      const SizedBox(height: 8),
      const Panel(
        color: MC.goldPale,
        padding: EdgeInsets.all(12),
        child: Tx('كيف؟ اضغط الزر، ثم وجّه الكاميرا إلى الأرض أو الطاولة وحرّك الهاتف ببطء حتى يظهر المجسّم. تستطيع تكبيره وتدويره بإصبعك، والمشي حوله! (يحتاج أندرويد يدعم ARCore وإنترنت.)'),
      ),
    ]);
  }
}

// ------------------------------------------------------------------ سُهيل في غرفتك
class SuhailARScreen extends StatefulWidget {
  const SuhailARScreen({super.key});
  @override
  State<SuhailARScreen> createState() => _SuhailARScreenState();
}

class _SuhailARScreenState extends State<SuhailARScreen> {
  final talking = ValueNotifier<double>(0);
  late final Scene3 scene = Scene3(humanParts(looks['suhail']!, talk: () => talking.value, labels: false), sky: const [Colors.transparent, Colors.transparent], camDist: 10, camHeight: 2.2);
  String line = '';
  bool busy = false;
  final hist = <String>[];

  Future<void> _say(String t) async {
    talking.value = 1;
    setState(() => line = t);
    await Voice.I.sayWith(t);
    talking.value = 0;
  }

  Future<void> _talk() async {
    if (!Voice.I.micSupported) {
      _say('Hi! I am Suhail. I am standing in your room! Use your phone to talk with me.');
      return;
    }
    await Voice.I.listen(
      listenFor: const Duration(seconds: 20),
      pauseFor: const Duration(seconds: 3),
      onText: (x, fin) async {
        if (!fin || x.trim().isEmpty) return;
        hist.add('Learner: $x');
        setState(() => busy = true);
        try {
          final s = AppScope.read(context);
          final r = await AiService(s.settings).askJson('''You are Suhail, a friendly 3D tutor who is "standing in the learner's room" through the camera (playful AR). Learner level CEFR ${(s.profile?.level ?? 'a2').toUpperCase()}.
Reply in 1–2 short sentences, maybe comment playfully about being in their room, and ask a simple question.
${hist.join('\n')}
Return ONLY JSON: {"reply":""}''', quick: true);
          if (r is Map) {
            hist.add('Suhail: ${r['reply']}');
            await _say('${r['reply'] ?? ''}');
          }
        } catch (e) {
          if (mounted) snack(context, errText(e));
        } finally {
          if (mounted) setState(() => busy = false);
        }
      },
      onStop: () {},
    );
  }

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) _say('Hello! Look, I am in your room! Tap the microphone and talk to me.');
    });
  }

  @override
  void dispose() {
    Voice.I.stopSpeaking();
    Voice.I.stopListening();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: MediaQuery.sizeOf(context).height - 120,
        child: CameraBackdrop(
          child: Stack(children: [
            Positioned.fill(child: Viewer3D(scene: scene, transparent: true, height: double.infinity, initialYaw: 0, initialPitch: 0.1, autoRotate: false)),
            if (line.isNotEmpty)
              Positioned(
                top: 16,
                left: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(18)),
                  child: En(line, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            Positioned(
              bottom: 20,
              left: 0,
              right: 0,
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                FloatingActionButton.large(heroTag: 'mic', onPressed: busy ? null : _talk, backgroundColor: MC.coral, child: Icon(busy ? Icons.hourglass_top_rounded : Icons.mic_rounded, color: Colors.white)),
                const SizedBox(width: 14),
                FloatingActionButton(heroTag: 'ar', onPressed: () => openInAR(context, 'suhail', 'Suhail'), backgroundColor: Colors.white, child: const Icon(Icons.view_in_ar_rounded, color: MC.violet)),
              ]),
            ),
          ]),
        ),
      );
}

// ------------------------------------------------------------------ صيد النجوم (تحرّك بالهاتف)
class StarHuntScreen extends StatefulWidget {
  const StarHuntScreen({super.key});
  @override
  State<StarHuntScreen> createState() => _StarHuntScreenState();
}

class _StarHuntScreenState extends State<StarHuntScreen> with SingleTickerProviderStateMixin {
  static const words = ['CAT', 'SUN', 'DOG', 'BOOK', 'STAR', 'FISH', 'TREE', 'BALL'];
  late String word;
  List<(double, double, String)> stars = []; // (زاوية أفقية، رأسية، الحرف)
  final got = <int>[];
  double yaw = 0, pitch = 0;
  StreamSubscription? sub;
  bool sensors = false;
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();

  @override
  void initState() {
    super.initState();
    _new();
    try {
      sub = gyroscopeEventStream(samplingPeriod: SensorInterval.gameInterval).listen((e) {
        sensors = true;
        setState(() {
          yaw += e.y * 0.02;
          pitch += e.x * 0.02;
          pitch = pitch.clamp(-1.0, 1.0);
        });
      }, onError: (_) {});
    } catch (_) {}
  }

  void _new() {
    word = words[_rng.nextInt(words.length)];
    stars = [for (final ch in word.split('')) (_rng.nextDouble() * 2 * math.pi - math.pi, (_rng.nextDouble() - 0.5) * 0.9, ch)];
    got.clear();
    Voice.I.say('Find the letters of the word $word!');
    setState(() {});
  }

  @override
  void dispose() {
    sub?.cancel();
    a.dispose();
    super.dispose();
  }

  void _tap(int i) {
    final need = got.length;
    if (word[need] != stars[i].$3 || got.contains(i)) {
      Voice.I.say('Find the letter ${word[need]}.');
      return;
    }
    setState(() => got.add(i));
    Voice.I.say(stars[i].$3);
    if (got.length == word.length) {
      Voice.I.say('$word! Well done!');
      celebrate(context);
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) _new();
      });
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: MediaQuery.sizeOf(context).height - 120,
        child: CameraBackdrop(
          child: GestureDetector(
            // بدون مستشعرات (كمبيوتر): اسحب بإصبعك/الماوس بدل تحريك الهاتف
            onPanUpdate: (d) => setState(() {
              yaw -= d.delta.dx / 200;
              pitch = (pitch - d.delta.dy / 200).clamp(-1.0, 1.0);
            }),
            child: LayoutBuilder(builder: (context, c) {
              return AnimatedBuilder(
                animation: a,
                builder: (context, _) => Stack(children: [
                  for (final (i, st) in stars.indexed)
                    if (!got.contains(i))
                      Builder(builder: (context) {
                        var dy = st.$1 - yaw;
                        dy = math.atan2(math.sin(dy), math.cos(dy));
                        final x = c.maxWidth / 2 + dy * c.maxWidth * 0.9;
                        final y = c.maxHeight / 2 + (st.$2 - pitch) * c.maxHeight * 0.9;
                        if (x < -60 || x > c.maxWidth + 60) return const SizedBox.shrink();
                        return Positioned(
                          left: x - 40,
                          top: y - 40 + math.sin(a.value * 2 * math.pi + i) * 6,
                          child: GestureDetector(
                            onTap: () => _tap(i),
                            child: Transform.rotate(
                              angle: a.value * 2 * math.pi * (i.isEven ? 1 : -1) * 0.1,
                              child: SizedBox(
                                width: 80,
                                height: 80,
                                child: Stack(alignment: Alignment.center, children: [
                                  const Text('⭐', style: TextStyle(fontSize: 70, shadows: [Shadow(color: Color(0xAAFFD54F), blurRadius: 20)])),
                                  Text(st.$3, style: display(24, color: MC.ink)),
                                ]),
                              ),
                            ),
                          ),
                        );
                      }),
                  Positioned(
                    top: 16,
                    left: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(18)),
                      child: Column(children: [
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            for (var k = 0; k < word.length; k++)
                              Container(
                                margin: const EdgeInsets.all(3),
                                width: 38,
                                height: 44,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(color: k < got.length ? MC.tealSoft : const Color(0xFFF1EEF8), borderRadius: BorderRadius.circular(10)),
                                child: Text(k < got.length ? word[k] : '?', style: display(22)),
                              ),
                          ]),
                        ),
                        Tx(sensors ? 'حرّك هاتفك حولك لتجد النجوم، والمس الحروف بالترتيب.' : 'اسحب الشاشة لتجد النجوم، والمس الحروف بالترتيب.', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5)),
                      ]),
                    ),
                  ),
                ]),
              );
            }),
          ),
        ),
      );
}

// ------------------------------------------------------------------ البطاقات السحرية
class MagicCardsScreen extends StatefulWidget {
  const MagicCardsScreen({super.key});
  @override
  State<MagicCardsScreen> createState() => _MagicCardsScreenState();
}

class _MagicCardsScreenState extends State<MagicCardsScreen> {
  final key = GlobalKey();
  String? found;
  bool busy = false;

  Future<void> _scan() async {
    try {
      final x = await ImagePicker().pickImage(source: isAndroid ? ImageSource.camera : ImageSource.gallery, maxWidth: 900, imageQuality: 70);
      if (x == null || !mounted) return;
      final bytes = await x.readAsBytes();
      setState(() => busy = true);
      final s = AppScope.read(context);
      final r = await AiService(s.settings).askJson('Which ONE English word is printed big on this card? Choose from: ${arModels.map((m) => m.$3).join(', ')}. Return ONLY JSON: {"word":""}', image: bytes, quick: true);
      final w = r is Map ? '${r['word']}'.toLowerCase() : '';
      final m = arModels.where((e) => e.$3.toLowerCase() == w || w.contains(e.$1)).firstOrNull;
      setState(() => found = m?.$1);
      if (m != null) {
        Voice.I.say('${m.$3}! It\'s magic!');
      } else if (mounted) {
        snack(context, 'لم أتعرّف على البطاقة. صوّرها قريبًا وفي إضاءة جيدة.');
      }
    } catch (e) {
      if (mounted) snack(context, errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = found == null ? null : arModels.firstWhere((e) => e.$1 == found);
    return PageBody(children: [
      const Panel(color: MC.tealSoft, child: Tx('١) اطبع البطاقات (PDF).  ٢) صوّر أي بطاقة بالتطبيق.  ٣) يخرج لك المجسّم ثلاثي الأبعاد وينطق اسمه، وتستطيع وضعه في غرفتك!')),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: GradientButton(label: busy ? 'لحظة…' : 'امسح بطاقة', icon: Icons.document_scanner_rounded, onPressed: busy ? null : _scan)),
        const SizedBox(width: 8),
        OutlinedButton.icon(onPressed: () => exportPdf(context, [key], 'mada-magic-cards'), icon: const Icon(Icons.print_rounded), label: const Tx('اطبع البطاقات')),
      ]),
      if (m != null) ...[
        const SizedBox(height: 10),
        Viewer3D(key: ValueKey(m.$1), scene: previewScene(m.$1), height: 320),
        Center(child: En(m.$3, textAlign: TextAlign.center, style: display(26))),
        TextButton.icon(onPressed: () => openInAR(context, m.$1, m.$3), icon: const Icon(Icons.view_in_ar_rounded), label: const Tx('ضعه في غرفتك')),
      ],
      const SizedBox(height: 12),
      RepaintBoundary(
        key: key,
        child: Container(
          color: Colors.white,
          padding: const EdgeInsets.all(12),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.85,
            children: [
              for (final x in arModels)
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: MC.violet, width: 3),
                    gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFF6F1FF), Color(0xFFFFF0F6)]),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(x.$2, style: const TextStyle(fontSize: 64)),
                    Text(x.$3, style: display(24)),
                    const Text('✨ Mada magic card', style: TextStyle(fontSize: 11, color: MC.muted)),
                  ]),
                ),
            ],
          ),
        ),
      ),
    ]);
  }
}

// ------------------------------------------------------------------ العدسة الحيّة
class LiveLensScreen extends StatefulWidget {
  const LiveLensScreen({super.key});
  @override
  State<LiveLensScreen> createState() => _LiveLensScreenState();
}

class _LiveLensScreenState extends State<LiveLensScreen> {
  final camKey = GlobalKey<CameraBackdropState>();
  List<Map> pins = [];
  bool live = false, busy = false;
  Timer? timer;
  int? active;

  Future<void> _tick() async {
    if (busy || !mounted) return;
    final bytes = await camKey.currentState?.snap();
    if (bytes == null || !mounted) return;
    busy = true;
    try {
      final s = AppScope.read(context);
      final r = await AiService(s.settings).askJson('''Identify up to 6 clearly visible objects in this camera frame for an English learner. For each give the centre position x,y (0–1 of width/height), the English noun with a/an, and Arabic. Never identify people by name.
Return ONLY JSON: {"pins":[{"x":0.5,"y":0.5,"en":"a cup","ar":"كوب"}]}''', image: bytes, quick: true);
      if (r is Map && mounted) setState(() => pins = (r['pins'] as List? ?? const []).whereType<Map>().toList());
    } catch (_) {
    } finally {
      busy = false;
    }
  }

  void _toggle() {
    setState(() => live = !live);
    timer?.cancel();
    if (live) {
      _tick();
      timer = Timer.periodic(const Duration(seconds: 6), (_) => _tick());
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: MediaQuery.sizeOf(context).height - 120,
        child: CameraBackdrop(
          key: camKey,
          child: LayoutBuilder(builder: (context, c) {
            return Stack(children: [
              for (final (i, p) in pins.indexed)
                AnimatedPositioned(
                  key: ValueKey('$i${p['en']}'),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOutBack,
                  left: (((p['x'] as num?)?.toDouble() ?? 0.5).clamp(0.05, 0.85)) * c.maxWidth,
                  top: (((p['y'] as num?)?.toDouble() ?? 0.5).clamp(0.08, 0.85)) * c.maxHeight,
                  child: GestureDetector(
                    onTap: () {
                      setState(() => active = i);
                      Voice.I.say('${p['en']}');
                    },
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.elasticOut,
                      builder: (context, v, child) => Transform.scale(scale: v, child: child),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xEE7C5CFF), Color(0xEEFF5FA8)]),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 8)],
                        ),
                        child: Text(active == i ? '${p['en']}\n${p['ar']}' : '${p['en']}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ),
                ),
              Positioned(
                bottom: 20,
                left: 20,
                right: 20,
                child: Column(children: [
                  if (live) const Tx('🔴 مباشر: تتحدّث الأسماء كل بضع ثوانٍ وأنت تحرّك الهاتف', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, shadows: [Shadow(blurRadius: 6)])),
                  const SizedBox(height: 8),
                  GradientButton(label: live ? 'أوقف العدسة' : 'شغّل العدسة الحيّة', icon: live ? Icons.stop_rounded : Icons.play_arrow_rounded, onPressed: _toggle),
                ]),
              ),
            ]);
          }),
        ),
      );
}

// ------------------------------------------------------------------ صيد الكلمات في بيتك
const huntTargets = [
  ('something red', 'شيئًا أحمر'), ('something round', 'شيئًا دائريًا'), ('something soft', 'شيئًا ناعمًا'), ('a cup or a glass', 'كوبًا أو كأسًا'),
  ('something made of wood', 'شيئًا من الخشب'), ('a book', 'كتابًا'), ('something you can wear', 'شيئًا تلبسه'), ('something green', 'شيئًا أخضر'),
  ('a fruit', 'فاكهة'), ('something with numbers', 'شيئًا عليه أرقام'), ('a shoe', 'حذاءً'), ('something that makes light', 'شيئًا يضيء'),
];

class WordHuntScreen extends StatefulWidget {
  const WordHuntScreen({super.key});
  @override
  State<WordHuntScreen> createState() => _WordHuntScreenState();
}

class _WordHuntScreenState extends State<WordHuntScreen> {
  late (String, String) t = huntTargets[_rng.nextInt(huntTargets.length)];
  bool busy = false;
  Map? res;
  int found = 0;

  Future<void> _check() async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.camera, maxWidth: 900, imageQuality: 70);
      if (x == null || !mounted) return;
      final b = await x.readAsBytes();
      setState(() => busy = true);
      final s = AppScope.read(context);
      final r = await AiService(s.settings).askJson('''Scavenger hunt for an English learner. The target was: "${t.$1}". Does the photo show it?
Return ONLY JSON: {"ok":true,"object":"what you see, in English with a/an","ar":"Arabic","sentence":"a short sentence describing it, e.g. This is a red apple."}''', image: b, quick: true);
      if (r is Map) {
        res = r;
        if (r['ok'] == true) {
          found++;
          Voice.I.say('Great! ${r['sentence'] ?? ''}');
          if (found % 3 == 0 && mounted) celebrate(context);
          AppScope.read(context).addXp(2);
        } else {
          Voice.I.say('Hmm, that is ${r['object'] ?? 'something else'}. Try again!');
        }
      }
    } catch (e) {
      if (mounted) snack(context, errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        Panel(
          gradient: const LinearGradient(colors: [Color(0xFFFFF1C9), Color(0xFFDFF7E9)]),
          child: Column(children: [
            const Text('🔎', style: TextStyle(fontSize: 54)),
            En('Find ${t.$1}!', textAlign: TextAlign.center, style: display(24)),
            Tx('ابحث في بيتك عن ${t.$2} وصوّره', style: const TextStyle(fontWeight: FontWeight.w700)),
            Tx('وجدت: $found', style: const TextStyle(color: MC.teal, fontWeight: FontWeight.w900)),
          ]),
        ),
        const SizedBox(height: 10),
        GradientButton(label: busy ? 'سُهيل يتحقّق…' : 'صوّر ما وجدته', icon: Icons.photo_camera_rounded, onPressed: busy ? null : _check),
        TextButton(
          onPressed: () {
            setState(() {
              t = huntTargets[_rng.nextInt(huntTargets.length)];
              res = null;
            });
            Voice.I.say('Find ${t.$1}!');
          },
          child: const Tx('مهمة أخرى'),
        ),
        if (res != null)
          Panel(
            color: res!['ok'] == true ? MC.tealSoft : MC.coralSoft,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Tx(res!['ok'] == true ? 'أحسنت! وجدتها ✓' : 'ليست هي، جرّب مرة أخرى', style: display(17)),
              En('${res!['object'] ?? ''} — ${res!['ar'] ?? ''}'),
              En('${res!['sentence'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
            ]),
          ),
      ]);
}
