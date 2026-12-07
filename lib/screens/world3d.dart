import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ai.dart';
import '../journey.dart';
import '../journey_data.dart';
import '../state.dart';
import '../theme.dart';
import '../three/engine.dart';
import '../three/models.dart';
import '../voice.dart';
import '../widgets.dart';
import '../world_data.dart';
import 'ar_lab.dart';
import 'characters_world.dart' show CharChatScreen;
import 'explorer.dart' show makeRoute;
import 'kids_play.dart' show celebrate;

// =====================================================================
// 🧊 عوالم مدى ثلاثية الأبعاد: مجسّمات حقيقية تدور بإصبعك وتتعلّم منها
// =====================================================================

final _rng = math.Random();

/// بطاقة كبيرة متحركة (تدرّج لوني يتنفّس ورمز يطفو)
class FancyTile extends StatefulWidget {
  final String emoji, title, sub;
  final List<Color> colors;
  final VoidCallback onTap;
  final String? badge;
  const FancyTile({super.key, required this.emoji, required this.title, required this.sub, required this.colors, required this.onTap, this.badge});
  @override
  State<FancyTile> createState() => _FancyTileState();
}

class _FancyTileState extends State<FancyTile> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: Duration(milliseconds: 2600 + widget.title.length * 37))..repeat(reverse: true);

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: a,
        builder: (context, _) {
          final v = Curves.easeInOut.transform(a.value);
          return Material(
            borderRadius: BorderRadius.circular(28),
            clipBehavior: Clip.antiAlias,
            elevation: 4,
            shadowColor: widget.colors.first.withValues(alpha: 0.5),
            child: InkWell(
              onTap: widget.onTap,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment(-1 + v, -1), end: Alignment(1, 1 - v), colors: widget.colors),
                ),
                child: Stack(children: [
                  // دوائر ضوء خلفية
                  Positioned(right: -20 + v * 20, top: -30, child: Container(width: 110, height: 110, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.18)))),
                  Positioned(left: -25, bottom: -35 + v * 15, child: Container(width: 90, height: 90, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.14)))),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.002)
                          ..rotateY((v - 0.5) * 0.9)
                          ..translate(0.0, -v * 8),
                        child: Text(widget.emoji, style: const TextStyle(fontSize: 50, shadows: [Shadow(color: Color(0x55000000), blurRadius: 12, offset: Offset(0, 6))])),
                      ),
                      const SizedBox(height: 6),
                      Tx(widget.title, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15.5, shadows: [Shadow(color: Color(0x44000000), blurRadius: 6)])),
                      Tx(widget.sub, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(color: Colors.white, fontSize: 11.5)),
                    ]),
                  ),
                  if (widget.badge != null)
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99)),
                        child: Tx(widget.badge!, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: widget.colors.first)),
                      ),
                    ),
                ]),
              ),
            ),
          );
        },
      );
}

Widget fancyGrid(List<FancyTile> tiles) => LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth > 900 ? 4 : (c.maxWidth > 520 ? 3 : 2);
      return GridView.count(
        crossAxisCount: cols,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.92,
        children: tiles,
      );
    });

// ------------------------------------------------------------------ البوابة
class Worlds3DHub extends StatelessWidget {
  const Worlds3DHub({super.key});

  @override
  Widget build(BuildContext context) {
    void go(String t, Widget w) => openPage(context, t, w);
    return PageBody(children: [
      Container(
        height: 230,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(30), boxShadow: [BoxShadow(color: const Color(0xFF7C5CFF).withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 10))]),
        child: Stack(children: [
          Positioned.fill(child: Viewer3D(scene: spaceScene(), height: 230, initialPitch: 0.45)),
          Positioned(
            right: 16,
            bottom: 14,
            left: 16,
            child: IgnorePointer(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Tx('عوالم ثلاثية الأبعاد ✨', style: display(24, color: Colors.white)),
                const Tx('اسحب لتدوير المشهد، وقرّب بإصبعين، والمس أي شيء لتسمع اسمه.', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      const SectionTitle('🌍 عوالم تعليمية'),
      fancyGrid([
        FancyTile(emoji: '🏠', title: 'بيت مدى', sub: 'غرفة تلمس أشياءها', colors: const [Color(0xFFFF8FB8), Color(0xFFB79CFF)], onTap: () => go('بيت مدى 3D', const Room3DScreen())),
        FancyTile(emoji: '🦁', title: 'حديقة الحيوانات', sub: 'حيوانات تتحرك', colors: const [Color(0xFFFFC94D), Color(0xFF5CC77A)], onTap: () => go('حديقة الحيوانات 3D', const Zoo3DScreen())),
        FancyTile(emoji: '🏛️', title: 'متحف كلماتك', sub: 'كلمات وحدتك الحالية', colors: const [Color(0xFF7C5CFF), Color(0xFF14A3B8)], onTap: () => go('متحف الكلمات 3D', const WordMuseum3D())),
        FancyTile(emoji: '🏙️', title: 'مدينة الاتجاهات', sub: 'Turn left at the bank', colors: const [Color(0xFF3D7BFF), Color(0xFF8FD3FF)], onTap: () => go('مدينة 3D', const City3DScreen())),
        FancyTile(emoji: '🪐', title: 'المجموعة الشمسية', sub: 'كواكب تدور', colors: const [Color(0xFF1B1446), Color(0xFF6A3FD8)], onTap: () => go('المجموعة الشمسية 3D', const Space3DScreen())),
        FancyTile(emoji: '🧍', title: 'جسم الإنسان', sub: 'المس الجزء لتعرف اسمه', colors: const [Color(0xFF14A3B8), Color(0xFF7FE0C0)], onTap: () => go('جسم الإنسان 3D', const Body3DScreen())),
      ]),
      const SizedBox(height: 18),
      const SectionTitle('🤖 شخصيات افتراضية'),
      fancyGrid([
        FancyTile(emoji: '🧑‍🎤', title: 'سُهيل المجسّم', sub: 'يتكلّم ويرمش ويلوّح', colors: const [Color(0xFFFF7A6B), Color(0xFFFFC94D)], onTap: () => go('سُهيل 3D', const Suhail3DScreen())),
        FancyTile(emoji: '📹', title: 'مكالمة فيديو', sub: 'وجه لوجه مع شخصية', colors: const [Color(0xFF2A2340), Color(0xFF7C5CFF)], onTap: () => go('مكالمة فيديو', const VideoCall3DScreen())),
        FancyTile(emoji: '🏘️', title: 'ساحة الشخصيات', sub: 'اقترب وتحدّث', colors: const [Color(0xFF22B07D), Color(0xFF8FD3FF)], onTap: () => go('ساحة الشخصيات', const Plaza3DScreen())),
        FancyTile(emoji: '👄', title: 'مدرّب الفم', sub: 'أين اللسان والشفتان؟', colors: const [Color(0xFFE0569B), Color(0xFFFF9F43)], onTap: () => go('مدرّب الفم', const MouthCoachScreen())),
      ]),
      const SizedBox(height: 18),
      const SectionTitle('📱 الواقع المعزز والعالم الحقيقي'),
      fancyGrid([
        FancyTile(emoji: '🪄', title: 'ضعه في غرفتك', sub: 'AR حقيقي على أندرويد', badge: 'AR', colors: const [Color(0xFF7C5CFF), Color(0xFFFF5FA8)], onTap: () => go('ضعه في غرفتك', const ARPlaceScreen())),
        FancyTile(emoji: '🧑‍🤝‍🧑', title: 'سُهيل في غرفتك', sub: 'على كاميرتك ويكلّمك', badge: 'AR', colors: const [Color(0xFFFF7A6B), Color(0xFF7C5CFF)], onTap: () => go('سُهيل في غرفتك', const SuhailARScreen())),
        FancyTile(emoji: '⭐', title: 'صيد النجوم', sub: 'حرّك هاتفك وابحث', badge: 'AR', colors: const [Color(0xFFFFC94D), Color(0xFFFF8FB8)], onTap: () => go('صيد النجوم', const StarHuntScreen())),
        FancyTile(emoji: '🃏', title: 'البطاقات السحرية', sub: 'اطبعها وامسحها', colors: const [Color(0xFF14A3B8), Color(0xFFB79CFF)], onTap: () => go('البطاقات السحرية', const MagicCardsScreen())),
        FancyTile(emoji: '🎥', title: 'العدسة الحيّة', sub: 'أسماء الأشياء وأنت تتحرك', badge: 'LIVE', colors: const [Color(0xFFE5484D), Color(0xFFFF9F43)], onTap: () => go('العدسة الحيّة', const LiveLensScreen())),
        FancyTile(emoji: '🔎', title: 'صيد الكلمات', sub: 'Find something red!', colors: const [Color(0xFF22B07D), Color(0xFFFFC94D)], onTap: () => go('صيد الكلمات', const WordHuntScreen())),
      ]),
    ]);
  }
}

// ------------------------------------------------------------------ عارض عام: لمس + مهمة «أين…؟»
class Explore3D extends StatefulWidget {
  final Scene3 scene;
  final String intro;
  final String Function(Part3 p)? sentence;
  final double height;
  const Explore3D({super.key, required this.scene, required this.intro, this.sentence, this.height = 420});
  @override
  State<Explore3D> createState() => _Explore3DState();
}

class _Explore3DState extends State<Explore3D> {
  String? sel, target;
  int right = 0, total = 0;
  bool quiz = false;
  String msg = '';

  List<Part3> get named => widget.scene.parts.where((p) => p.pickable && p.en.isNotEmpty).toList();

  void _ask() {
    final l = named;
    final p = l[_rng.nextInt(l.length)];
    setState(() {
      target = p.id;
      msg = '';
    });
    Voice.I.say('Where is the ${p.en}?');
  }

  void _tap(String id) {
    final p = widget.scene.parts.where((x) => x.id == id).firstOrNull;
    if (p == null || p.en.isEmpty) return;
    setState(() => sel = id);
    if (!quiz) {
      Voice.I.say(widget.sentence?.call(p) ?? 'This is the ${p.en}.');
      return;
    }
    total++;
    if (id == target) {
      right++;
      AppScope.read(context).addXp(1);
      setState(() => msg = '✓ ${p.en} — ${p.ar}');
      Voice.I.say('Yes! The ${p.en}!');
      if (right % 5 == 0) celebrate(context);
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (mounted && quiz) _ask();
      });
    } else {
      final want = widget.scene.parts.firstWhere((x) => x.id == target);
      setState(() => msg = 'هذا ${p.ar} (${p.en}). ابحث عن ${want.ar}.');
      Voice.I.say('That is the ${p.en}.');
    }
  }

  @override
  void dispose() {
    Voice.I.stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = sel == null ? null : widget.scene.parts.where((x) => x.id == sel).firstOrNull;
    return PageBody(children: [
      Wrap(spacing: 6, children: [
        ChoiceChip(label: const Tx('👆 استكشف'), selected: !quiz, onSelected: (_) => setState(() => quiz = false)),
        ChoiceChip(
          label: Tx('🎯 أين هو؟ ${quiz ? '($right/$total)' : ''}'),
          selected: quiz,
          onSelected: (_) {
            setState(() => quiz = true);
            _ask();
          },
        ),
      ]),
      const SizedBox(height: 8),
      if (quiz && target != null)
        Panel(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(child: En('Where is the ${widget.scene.parts.firstWhere((x) => x.id == target).en}?', style: display(19))),
            IconButton(onPressed: () => Voice.I.say('Where is the ${widget.scene.parts.firstWhere((x) => x.id == target).en}?'), icon: const Icon(Icons.volume_up_rounded)),
          ]),
        )
      else
        Muted(widget.intro),
      const SizedBox(height: 8),
      Viewer3D(scene: widget.scene, onTap: _tap, highlight: {if (!quiz && sel != null) sel!}, height: widget.height),
      const SizedBox(height: 8),
      if (msg.isNotEmpty) Tx(msg, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w900, color: msg.startsWith('✓') ? MC.teal : MC.coral)),
      if (!quiz && p != null)
        Panel(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                En(p.en, style: display(22)),
                Tx(p.ar, style: const TextStyle(fontWeight: FontWeight.w800, color: MC.coral)),
                if (widget.sentence != null) En(widget.sentence!(p), style: const TextStyle(color: MC.body)),
              ]),
            ),
            SpeakButton(widget.sentence?.call(p) ?? p.en),
          ]),
        ),
    ]);
  }
}

class Room3DScreen extends StatelessWidget {
  const Room3DScreen({super.key});
  @override
  Widget build(BuildContext context) => Explore3D(
        scene: roomScene(),
        intro: 'غرفة كاملة: المس السرير أو النافذة أو الدبدوب لتسمع اسمه وجملة عنه، ثم جرّب «أين هو؟».',
        sentence: (p) => 'This is the ${p.en}. ${const {
              'bed': 'I sleep in my bed.',
              'window': 'I open the window in the morning.',
              'wardrobe': 'My clothes are in the wardrobe.',
              'table': 'I study at the table.',
              'chair': 'I sit on the chair.',
              'lamp': 'The lamp gives light.',
              'plant': 'I water the plant every day.',
              'rug': 'The rug is soft and pink.',
              'books': 'I love reading books.',
              'clock': 'The clock tells the time.',
              'ball': 'Let\'s play with the ball!',
              'teddy': 'My teddy bear is my friend.',
            }[p.id] ?? ''}',
      );
}

class Zoo3DScreen extends StatelessWidget {
  const Zoo3DScreen({super.key});
  @override
  Widget build(BuildContext context) => Explore3D(
        scene: zooScene(),
        intro: 'حيوانات حقيقية التجسيم تتحرك أمامك. المس الحيوان لتسمع اسمه وماذا يفعل.',
        sentence: (p) {
          final a = zooAnimals.where((x) => x.$1 == p.id).firstOrNull;
          return a == null ? p.en : 'The ${a.$3} ${a.$5}.';
        },
      );
}

class Space3DScreen extends StatelessWidget {
  const Space3DScreen({super.key});
  @override
  Widget build(BuildContext context) => Explore3D(
        scene: spaceScene(),
        intro: 'الكواكب تدور حول الشمس. المس كوكبًا لتسمع اسمه، والمس الأرض لتجد القمر بجانبها.',
        sentence: (p) => const {
              'sun': 'The Sun is a star. It is very hot.',
              'mercury': 'Mercury is the closest planet to the Sun.',
              'venus': 'Venus is the hottest planet.',
              'earth': 'Earth is our home. It has water and air.',
              'mars': 'Mars is the red planet.',
              'jupiter': 'Jupiter is the biggest planet.',
              'saturn': 'Saturn has beautiful rings.',
              'moon': 'The Moon goes around the Earth.',
            }[p.id] ??
            p.en,
        height: 440,
      );
}

class Body3DScreen extends StatelessWidget {
  const Body3DScreen({super.key});
  @override
  Widget build(BuildContext context) => Explore3D(
        scene: bodyScene(),
        intro: 'جسم مجسّم: المس الرأس أو العينين أو اليد لتعرف الاسم. دوّره لترى الجهة الأخرى.',
        sentence: (p) => const {
              'head': 'I think with my head.',
              'eyes': 'I see with my eyes.',
              'ears': 'I hear with my ears.',
              'nose': 'I smell with my nose.',
              'mouth': 'I eat and speak with my mouth.',
              'armR': 'I wave with my hand.',
              'armL': 'I carry bags with my arm.',
              'legs': 'I walk and run with my legs.',
              'feet': 'I wear shoes on my feet.',
              'hair': 'I brush my hair.',
              'neck': 'My neck holds my head.',
              'body': 'My heart is in my chest.',
            }[p.id] ??
            p.en,
        height: 460,
      );
}

// ------------------------------------------------------------------ متحف الكلمات
class WordMuseum3D extends StatefulWidget {
  const WordMuseum3D({super.key});
  @override
  State<WordMuseum3D> createState() => _WordMuseum3DState();
}

class _WordMuseum3DState extends State<WordMuseum3D> {
  List<Map> words = [];
  bool busy = true;
  String err = '', title = '';
  String? sel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final s = AppScope.read(context);
    final lv = s.profile?.level ?? 'a1';
    final nx = nextStep(s.journey, lv);
    final unit = journeyUnits[lv]![(nx?.$1 ?? 0).clamp(0, 7)];
    title = unit.topicAr;
    final key = 'museum:$lv:${unit.topicEn}';
    try {
      Map? r;
      if (s.cache[key] != null) r = jsonDecode(s.cache[key]!) as Map;
      r ??= await AiService(s.settings).askJson('''For an English learner at CEFR ${lv.toUpperCase()}, list the 8 most useful nouns or short phrases for the topic "${unit.topicEn}". Each must be easy to show with ONE emoji.
Return ONLY JSON: {"words":[{"en":"word","ar":"Arabic","emoji":"one emoji","sentence":"a short example sentence"}]}''', quick: true) as Map?;
      if (r != null) {
        s.putCache(key, jsonEncode(r));
        words = (r['words'] as List? ?? const []).whereType<Map>().take(8).toList();
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Scene3 get scene {
    final n = math.max(1, words.length);
    return Scene3(
      [
        Part3('floor', cylinder(5.2, 0.2, const Color(0xFFF1E9FF), seg: 32, at: const V3(0, -0.1, 0)), pickable: false),
        for (var i = 0; i < words.length; i++)
          Part3('w$i', Mesh.merge([
            cylinder(0.55, 1.1, Colors.white, at: const V3(0, 0.55, 0), seg: 14),
            cylinder(0.65, 0.12, Pal.gold, at: const V3(0, 1.15, 0), seg: 14),
            cylinder(0.65, 0.12, Pal.lilac, at: const V3(0, 0.06, 0), seg: 14),
          ]), en: '${words[i]['en']}', ar: '${words[i]['ar']}', pos: V3(math.cos(i * 2 * math.pi / n) * 3.4, 0, math.sin(i * 2 * math.pi / n) * 3.4)),
        Part3('arch', Mesh.merge([
          cylinder(0.25, 3.5, Pal.cream, at: const V3(-1.2, 1.75, -0.2)),
          cylinder(0.25, 3.5, Pal.cream, at: const V3(1.2, 1.75, -0.2)),
          box(3.2, 0.4, 0.7, Pal.cream, at: const V3(0, 3.6, -0.2)),
        ]), pickable: false),
      ],
      boards: [
        for (var i = 0; i < words.length; i++)
          Billboard('w$i', '${words[i]['emoji'] ?? '⭐'}', V3(math.cos(i * 2 * math.pi / n) * 3.4, 2.0, math.sin(i * 2 * math.pi / n) * 3.4),
              label: '${words[i]['en']}', size: 1.0, bob: (t) => math.sin(t * 2 + i) * 0.15),
      ],
      sky: const [Color(0xFFEDE4FF), Color(0xFFFFE6F2)],
      camDist: 12,
      camHeight: 1,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (busy) return const Center(child: CircularProgressIndicator());
    final w = sel == null ? null : words[int.parse(sel!.substring(1))];
    return PageBody(children: [
      ErrorText(err),
      Tx('🏛️ قاعة «$title»: كلمات وحدتك الحالية في «رحلتي»', style: display(16)),
      const SizedBox(height: 8),
      if (words.isNotEmpty)
        Viewer3D(
          scene: scene,
          height: 420,
          highlight: {if (sel != null) sel!},
          onTap: (id) {
            setState(() => sel = id);
            final x = words[int.parse(id.substring(1))];
            Voice.I.say('${x['en']}. ${x['sentence'] ?? ''}');
          },
        ),
      if (w != null)
        Panel(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Text('${w['emoji']}', style: const TextStyle(fontSize: 44)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                En('${w['en']}', style: display(20)),
                Text('${w['ar']}', style: const TextStyle(fontWeight: FontWeight.w800, color: MC.coral)),
                En('${w['sentence'] ?? ''}', style: const TextStyle(color: MC.body)),
              ]),
            ),
            IconButton(
              icon: const Icon(Icons.bookmark_add_rounded, color: MC.violet),
              onPressed: () {
                AppScope.read(context).addWords([Word(word: '${w['en']}', ar: '${w['ar']}', example: '${w['sentence'] ?? ''}', date: dayKey())]);
                snack(context, 'حُفظت ✓');
              },
            ),
          ]),
        ),
    ]);
  }
}

// ------------------------------------------------------------------ مدينة الاتجاهات
class City3DScreen extends StatefulWidget {
  const City3DScreen({super.key});
  @override
  State<City3DScreen> createState() => _City3DScreenState();
}

class _City3DScreenState extends State<City3DScreen> {
  final grid = <(int, int), int>{};
  (int, int) target = (0, 0);
  List<String> steps = [];
  int turns = 1, score = 0, total = 0;
  String msg = '';
  Scene3? scene;

  @override
  void initState() {
    super.initState();
    _new();
  }

  void _new() {
    final r = makeRoute(_rng, size: 5, turns: turns);
    grid.clear();
    final ids = List.generate(cityPlaces.length, (i) => i)..shuffle(_rng);
    grid[r.$1] = ids[0];
    var k = 1;
    for (var j = 0; j < 30 && grid.length < 9; j++) {
      final c = (_rng.nextInt(5), _rng.nextInt(5));
      if (!grid.containsKey(c) && c != (2, 4)) grid[c] = ids[k++ % ids.length];
    }
    setState(() {
      target = r.$1;
      steps = r.$2;
      msg = '';
      scene = cityScene(grid);
    });
    Voice.I.say('You are at the start, facing north. ${steps.join(' ')} Where are you?');
  }

  void _tap(String id) {
    if (!id.startsWith('b')) return;
    final p = id.substring(1).split('_');
    final c = (int.parse(p[0]), int.parse(p[1]));
    final ok = c == target;
    total++;
    if (ok) {
      score++;
      AppScope.read(context).addXp(2);
      if (score % 3 == 0 && turns < 3) turns++;
    }
    final place = cityPlaces[grid[target]!];
    setState(() => msg = ok ? '✓ وصلت إلى ${place.$4}!' : 'لا، الوجهة الصحيحة: ${place.$4} (${place.$3})');
    Voice.I.say(ok ? 'Yes! You are at ${place.$3}.' : 'No. You are at ${place.$3}.');
    Future.delayed(const Duration(milliseconds: 1800), () {
      if (mounted) _new();
    });
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        Panel(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Expanded(child: Tx('🧍 أنت عند العلامة الحمراء أمام المدينة، ووجهك إلى الداخل (north).', style: TextStyle(fontWeight: FontWeight.w800))),
              Text('$score/$total', style: display(17, color: MC.teal)),
            ]),
            for (final s in steps) En('• $s', style: const TextStyle(fontWeight: FontWeight.w700)),
            TextButton.icon(onPressed: () => Voice.I.say(steps.join(' ')), icon: const Icon(Icons.volume_up_rounded), label: const Tx('اسمع الاتجاهات')),
          ]),
        ),
        const SizedBox(height: 8),
        if (scene != null) Viewer3D(scene: scene!, onTap: _tap, height: 430, initialYaw: 0, initialPitch: 0.75, autoRotate: false),
        if (msg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Tx(msg, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w900, color: msg.startsWith('✓') ? MC.teal : MC.coral))),
      ]);
}

// ------------------------------------------------------------------ سُهيل المجسّم يتكلّم
class _Talker {
  final talking = ValueNotifier<double>(0);
  Future<void> say(String text, {double tone = 1.0}) async {
    talking.value = 1;
    try {
      await Voice.I.sayWith(text, tone: tone);
    } finally {
      talking.value = 0;
    }
  }
}

class Suhail3DScreen extends StatefulWidget {
  const Suhail3DScreen({super.key});
  @override
  State<Suhail3DScreen> createState() => _Suhail3DScreenState();
}

class _Suhail3DScreenState extends State<Suhail3DScreen> {
  final talker = _Talker();
  late final scene = suhailScene(talk: () => talker.talking.value);
  final input = TextEditingController();
  final msgs = <(bool, String)>[];
  bool busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reply(null));
  }

  @override
  void dispose() {
    input.dispose();
    Voice.I.stopSpeaking();
    super.dispose();
  }

  Future<void> _reply(String? user) async {
    final s = AppScope.read(context);
    if (user != null && user.trim().isNotEmpty) msgs.add((false, user.trim()));
    input.clear();
    setState(() => busy = true);
    try {
      final r = await AiService(s.settings).askJson('''You are Suhail, a cheerful 3D tutor character in the Mada app, talking with an Arab learner at CEFR ${(s.profile?.level ?? 'a2').toUpperCase()}.
Reply in 1–2 short, warm sentences and ask one easy question. If the learner made a mistake, include the corrected sentence in "fix".
Conversation:
${msgs.isEmpty ? '(greet the learner, introduce yourself as a 3D friend who can wave and talk)' : msgs.map((m) => '${m.$1 ? 'Suhail' : 'Learner'}: ${m.$2}').join('\n')}
Return ONLY JSON: {"reply":"","fix":""}''', quick: true);
      if (r is Map) {
        final reply = '${r['reply'] ?? ''}';
        if ('${r['fix'] ?? ''}'.isNotEmpty) msgs.add((true, '✓ ${r['fix']}'));
        msgs.add((true, reply));
        setState(() => busy = false);
        await talker.say(reply);
      }
    } catch (e) {
      if (mounted) snack(context, errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _mic() async {
    if (!Voice.I.micSupported) return;
    await Voice.I.listen(
      listenFor: const Duration(seconds: 20),
      pauseFor: const Duration(seconds: 3),
      onText: (x, fin) {
        input.text = x;
        if (fin) _reply(x);
      },
      onStop: () {},
    );
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        Viewer3D(scene: scene, height: 380, initialYaw: 0, initialPitch: 0.12, autoRotate: false),
        const SizedBox(height: 8),
        for (final m in msgs.reversed.take(4).toList().reversed)
          Align(
            alignment: m.$1 ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
            child: Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: m.$1 ? Colors.white : MC.coralSoft, borderRadius: BorderRadius.circular(16)),
              child: En(m.$2, style: TextStyle(color: m.$2.startsWith('✓') ? MC.teal : MC.ink, fontWeight: m.$2.startsWith('✓') ? FontWeight.w800 : FontWeight.w500)),
            ),
          ),
        if (busy) const LinearProgressIndicator(),
        Row(children: [
          Expanded(child: TextField(controller: input, textDirection: TextDirection.ltr, onSubmitted: busy ? null : _reply, decoration: InputDecoration(hintText: tr('اكتب بالإنجليزية…'), border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(24)))))),
          if (Voice.I.micSupported) IconButton.filledTonal(onPressed: busy ? null : _mic, icon: const Icon(Icons.mic_rounded)),
          IconButton.filled(onPressed: busy ? null : () => _reply(input.text), icon: const Icon(Icons.send_rounded)),
        ]),
      ]);
}

// ------------------------------------------------------------------ مكالمة فيديو مع شخصية
class VideoCall3DScreen extends StatefulWidget {
  const VideoCall3DScreen({super.key});
  @override
  State<VideoCall3DScreen> createState() => _VideoCall3DScreenState();
}

class _VideoCall3DScreenState extends State<VideoCall3DScreen> {
  int who = 0;
  final talker = _Talker();
  final lines = <(bool, String)>[];
  bool busy = false, live = false, listening = false;
  String heard = '';
  Scene3? scene;
  DateTime? started;

  static const cast = ['emma', 'lee', 'sara', 'leo', 'nova', 'joe'];

  WCharacter get c => worldCharacters.firstWhere((x) => x.id == cast[who]);

  void _build() => scene = faceScene(looks[cast[who]]!, talk: () => talker.talking.value);

  @override
  void initState() {
    super.initState();
    _build();
  }

  @override
  void dispose() {
    live = false;
    Voice.I.stopSpeaking();
    Voice.I.stopListening();
    super.dispose();
  }

  Future<void> _turn(String? user) async {
    final s = AppScope.read(context);
    if (user != null && user.trim().isNotEmpty) lines.add((false, user.trim()));
    setState(() => busy = true);
    try {
      final r = await AiService(s.settings).askJson('''You are ${c.persona}, on a friendly VIDEO CALL with an Arab learner of English (CEFR ${(s.profile?.level ?? 'a2').toUpperCase()}).
Speak naturally in 1–2 short sentences, react to what they said, and ask a question. Stay safe and kind.
Call so far:
${lines.isEmpty ? '(answer the call: say hello by name and smile)' : lines.map((m) => '${m.$1 ? c.name : 'Learner'}: ${m.$2}').join('\n')}
Return ONLY JSON: {"reply":""}''', quick: true);
      if (r is Map && live) {
        final reply = '${r['reply'] ?? ''}';
        lines.add((true, reply));
        setState(() => busy = false);
        await talker.say(reply, tone: c.pitch);
        if (live && mounted) _listen();
      }
    } catch (e) {
      if (mounted) snack(context, errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _listen() async {
    if (!Voice.I.micSupported || !live) return;
    setState(() {
      listening = true;
      heard = '';
    });
    await Voice.I.listen(
      listenFor: const Duration(seconds: 25),
      pauseFor: const Duration(seconds: 3),
      onText: (x, fin) {
        if (!mounted) return;
        setState(() => heard = x);
        if (fin) {
          setState(() => listening = false);
          if (x.trim().isNotEmpty) _turn(x);
        }
      },
      onStop: () {
        if (mounted) setState(() => listening = false);
      },
    );
  }

  void _start() {
    setState(() {
      live = true;
      started = DateTime.now();
      lines.clear();
    });
    _turn(null);
  }

  void _end() {
    live = false;
    Voice.I.stopSpeaking();
    Voice.I.stopListening();
    final mins = started == null ? 0 : DateTime.now().difference(started!).inMinutes;
    AppScope.read(context).addXp(3 + mins * 2);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (!live) {
      return PageBody(children: [
        const Tx('اختر من تريد الاتصال به:', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (i, id) in cast.indexed)
            ChoiceChip(
              avatar: Text(worldCharacters.firstWhere((x) => x.id == id).emoji),
              label: Text(worldCharacters.firstWhere((x) => x.id == id).name),
              selected: who == i,
              onSelected: (_) => setState(() {
                who = i;
                _build();
              }),
            ),
        ]),
        const SizedBox(height: 10),
        Viewer3D(scene: scene!, height: 340, initialYaw: 0, initialPitch: 0.05, autoRotate: false),
        const SizedBox(height: 10),
        GradientButton(label: 'اتصل بـ ${c.name}', icon: Icons.videocam_rounded, onPressed: _start),
        if (!Voice.I.micSupported) const Padding(padding: EdgeInsets.only(top: 8), child: Muted('المايك غير مدعوم هنا؛ المكالمة الصوتية تعمل على الهاتف.')),
      ]);
    }
    return Container(
      color: const Color(0xFF14102B),
      child: SafeArea(
        child: Column(children: [
          Expanded(
            child: Stack(children: [
              Positioned.fill(child: Viewer3D(scene: scene!, height: double.infinity, initialYaw: 0, initialPitch: 0.05, autoRotate: false, transparent: true)),
              Positioned(
                top: 10,
                right: 14,
                child: Row(children: [
                  const Icon(Icons.circle, color: Colors.redAccent, size: 12),
                  const SizedBox(width: 6),
                  Text(c.name, style: display(18, color: Colors.white)),
                ]),
              ),
              Positioned(
                left: 14,
                right: 14,
                bottom: 10,
                child: Column(children: [
                  if (lines.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(14)),
                      child: Text(lines.last.$2, textAlign: TextAlign.center, textDirection: TextDirection.ltr, style: const TextStyle(color: Colors.white, fontSize: 16)),
                    ),
                  if (listening)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(heard.isEmpty ? '🎙️ …' : '🎙️ $heard', textDirection: TextDirection.ltr, style: const TextStyle(color: Colors.white70)),
                    ),
                ]),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: Colors.white24, minimumSize: const Size(60, 60)),
                onPressed: busy || listening ? null : _listen,
                icon: const Icon(Icons.mic_rounded, color: Colors.white),
              ),
              IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: Colors.redAccent, minimumSize: const Size(68, 68)),
                onPressed: _end,
                icon: const Icon(Icons.call_end_rounded, color: Colors.white, size: 30),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ------------------------------------------------------------------ ساحة الشخصيات
class Plaza3DScreen extends StatelessWidget {
  const Plaza3DScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const cast = ['emma', 'lee', 'sara', 'leo', 'nova'];
    final parts = <Part3>[
      Part3('fountain', Mesh.merge([
        cylinder(1.2, 0.5, Pal.cream, at: const V3(0, 0.25, 0), seg: 20),
        cylinder(1.0, 0.08, const Color(0xFF7ED0F5), at: const V3(0, 0.52, 0), seg: 20, glow: true),
        cylinder(0.15, 1.2, Pal.cream, at: const V3(0, 1.0, 0)),
        sphere(0.35, const Color(0xFF9FE3FF), at: const V3(0, 1.7, 0), glow: true),
      ]), pickable: false, anim: breathe(0.02, 3)),
      for (final (i, id) in cast.indexed)
        ...humanParts(looks[id]!, at: V3(math.cos(i * 2 * math.pi / cast.length) * 3.6, 0, math.sin(i * 2 * math.pi / cast.length) * 3.6),
                ry: -i * 2 * math.pi / cast.length - math.pi / 2, prefix: '$id:', wave: i.isEven, labels: false)
            .map((p) => Part3(p.id, p.mesh.transform(scale: const V3(0.55, 0.55, 0.55)), pos: p.pos, ry: p.ry, anim: p.anim,
                meshAt: p.meshAt == null ? null : (t) => p.meshAt!(t).transform(scale: const V3(0.55, 0.55, 0.55)), en: id, ar: id)),
    ];
    final scene = Scene3(parts,
        boards: [
          for (final (i, id) in cast.indexed)
            Billboard('$id:', worldCharacters.firstWhere((x) => x.id == id).emoji,
                V3(math.cos(i * 2 * math.pi / cast.length) * 3.6, 2.9, math.sin(i * 2 * math.pi / cast.length) * 3.6),
                label: worldCharacters.firstWhere((x) => x.id == id).name, size: 0.7, bob: (t) => math.sin(t * 2 + i) * 0.1),
        ],
        sky: const [Color(0xFFCFF4FF), Color(0xFFFFF0D9)],
        ground: const Color(0xFFE9DCC8),
        groundR: 5.5,
        camDist: 13,
        camHeight: 1);
    return PageBody(children: [
      const Muted('شخصيات مدى تعيش هنا. المس أي شخصية لتبدأ معها محادثة، وهي تتذكّرك في المرة القادمة.'),
      const SizedBox(height: 8),
      Viewer3D(
        scene: scene,
        height: 460,
        onTap: (id) {
          final cid = id.split(':').first;
          final ch = worldCharacters.where((x) => x.id == cid).firstOrNull;
          if (ch != null) openPage(context, ch.name, CharChatScreen(char: ch));
        },
      ),
    ]);
  }
}

// ------------------------------------------------------------------ مدرّب الفم
const mouthSounds = [
  ('th', 'think, three, thank', 'ضع طرف لسانك بين أسنانك الأمامية وأخرج الهواء بلطف.', 'tongueOut'),
  ('v', 'very, voice, love', 'أسنانك العليا تلمس شفتك السفلى، مع اهتزاز الصوت (ليس f).', 'lipBite'),
  ('p', 'pen, happy, stop', 'أطبق الشفتين ثم افتحهما بنفخة هواء قوية (ليس b).', 'lipsClosed'),
  ('r', 'red, right, very', 'اسحب لسانك للخلف دون أن يلمس سقف الفم، والشفتان مستديرتان قليلًا.', 'tongueBack'),
  ('w', 'water, we, window', 'شفتان مستديرتان جدًا كأنك تقول «و» ثم افتحهما.', 'round'),
  ('sh', 'she, shop, fish', 'شفتان للأمام قليلًا، واللسان قريب من سقف الفم.', 'round'),
  ('ee', 'see, tree, eat', 'ابتسم ابتسامة عريضة، واللسان مرتفع للأمام.', 'smile'),
  ('æ', 'cat, apple, black', 'افتح فمك واسعًا، والفك للأسفل، واللسان منخفض.', 'open'),
];

class MouthCoachScreen extends StatefulWidget {
  const MouthCoachScreen({super.key});
  @override
  State<MouthCoachScreen> createState() => _MouthCoachScreenState();
}

class _MouthCoachScreenState extends State<MouthCoachScreen> with SingleTickerProviderStateMixin {
  int i = 0;
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = mouthSounds[i];
    return PageBody(children: [
      SizedBox(
        height: 46,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final (k, m) in mouthSounds.indexed)
            Padding(padding: const EdgeInsetsDirectional.only(end: 6), child: ChoiceChip(label: Text('/${m.$1}/'), selected: i == k, onSelected: (_) => setState(() => i = k))),
        ]),
      ),
      const SizedBox(height: 10),
      Container(
        height: 280,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), gradient: const LinearGradient(colors: [Color(0xFFFFE3F1), Color(0xFFE6E0FF)])),
        child: AnimatedBuilder(animation: a, builder: (context, _) => CustomPaint(painter: _MouthPainter(s.$4, Curves.easeInOut.transform(a.value)), size: Size.infinite)),
      ),
      const SizedBox(height: 10),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('/${s.$1}/', style: display(30, color: MC.violet), textDirection: TextDirection.ltr),
          Tx(s.$3, style: const TextStyle(height: 1.6, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Row(children: [Expanded(child: En(s.$2, style: display(18))), SpeakButton(s.$2.replaceAll(',', '.'))]),
        ]),
      ),
      const Muted('الرسم يتحرّك بين وضع الراحة ووضع نطق الصوت. قلّده أمام المرآة، ثم سجّل صوتك في «النطق».'),
    ]);
  }
}

class _MouthPainter extends CustomPainter {
  final String shape;
  final double v; // ٠ راحة ← ١ نطق
  _MouthPainter(this.shape, this.v);

  @override
  void paint(Canvas c, Size s) {
    final cx = s.width / 2, cy = s.height / 2;
    final w = math.min(s.width * 0.7, 300.0);
    double open = 18, width = w * 0.55, round = 0;
    var tongueOut = 0.0, tongueBack = 0.0, bite = 0.0;
    switch (shape) {
      case 'tongueOut':
        open = 20 + 10 * v;
        tongueOut = v;
      case 'lipBite':
        open = 12;
        bite = v;
      case 'lipsClosed':
        open = 18 * (1 - v) + 2;
      case 'tongueBack':
        open = 26;
        round = 0.3 * v;
        tongueBack = v;
      case 'round':
        open = 22 + 6 * v;
        round = v;
      case 'smile':
        open = 14;
        width = w * (0.55 + 0.2 * v);
      case 'open':
        open = 18 + 40 * v;
    }
    width *= 1 - round * 0.45;
    // الوجه
    c.drawOval(Rect.fromCenter(center: Offset(cx, cy), width: w, height: w * 0.85), Paint()..color = const Color(0xFFF7D3B5));
    // الفم: الشفتان
    final mouth = Rect.fromCenter(center: Offset(cx, cy + 20), width: width, height: open + 30);
    c.drawOval(mouth, Paint()..color = const Color(0xFFD9566E));
    final inner = Rect.fromCenter(center: Offset(cx, cy + 20), width: width * 0.8, height: open);
    c.drawOval(inner, Paint()..color = const Color(0xFF5A1E2D));
    // الأسنان العليا
    if (open > 6) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, inner.top + 5 + bite * 8), width: width * 0.5, height: 10), const Radius.circular(4)), Paint()..color = Colors.white);
    }
    // اللسان
    final tongue = Paint()..color = const Color(0xFFFF8FA3);
    if (open > 6) {
      final ty = inner.bottom - open * 0.35 - tongueBack * 6;
      final tw = width * (0.5 - tongueBack * 0.2);
      c.drawOval(Rect.fromCenter(center: Offset(cx, ty + tongueOut * -4), width: tw, height: open * 0.6 + tongueOut * 10), tongue);
      if (tongueOut > 0.05) {
        c.drawOval(Rect.fromCenter(center: Offset(cx, inner.top + 6), width: tw * 0.6, height: 14 * tongueOut + 4), tongue);
      }
    }
    // العينان وابتسامة الخدّين
    for (final dx in [-w * 0.18, w * 0.18]) {
      c.drawCircle(Offset(cx + dx, cy - w * 0.15), 10, Paint()..color = const Color(0xFF2A2340));
      c.drawCircle(Offset(cx + dx + 3, cy - w * 0.15 - 3), 3, Paint()..color = Colors.white);
    }
    // أسهم الهواء
    if (shape == 'lipsClosed' && v > 0.8 || shape == 'tongueOut' && v > 0.5) {
      final p = Paint()
        ..color = MC.teal
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke;
      for (var k = 0; k < 3; k++) {
        c.drawLine(Offset(cx - 20 + k * 20, mouth.bottom + 8), Offset(cx - 26 + k * 26, mouth.bottom + 28), p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MouthPainter o) => o.v != v || o.shape != shape;
}
