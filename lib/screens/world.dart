import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ai.dart';
import '../cloud.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';
import '../world_data.dart';

// =====================================================================
// 🌍 عوالم مدى: مشاهد مجسّمة متحركة (منظور ثلاثي الأبعاد) بمهام لغوية
// =====================================================================

final _rng = math.Random();

/// عدد عناصر «مدينة مدى» الظاهرة حسب نقاطك (المدينة تكبر معك)
int cityVisible(int xp, int total) => (5 + xp ~/ 80).clamp(5, total);

/// صعوبة المهام التكيّفية: نجاحان متتاليان يرفعانها، والخطأ يخفضها
int nextDifficulty(int d, bool ok, int streak) => ok ? (streak >= 2 ? math.min(4, d + 1) : d) : math.max(1, d - 1);

Color _hex(String s, Color f) {
  final h = s.replaceAll('#', '');
  final v = int.tryParse(h.length == 6 ? 'FF$h' : h, radix: 16);
  return v == null ? f : Color(v);
}

// ------------------------------------------------------------------ تخزين العوالم المصنوعة
class WorldStore {
  static const _k = 'mada_worlds';

  static Zone fromJson(Map m) {
    final sky = (m['sky'] as List?) ?? const [];
    return Zone(
      '${m['id'] ?? 'w${DateTime.now().millisecondsSinceEpoch}'}',
      '${m['title_ar'] ?? m['title'] ?? 'عالمي'}',
      '${m['title'] ?? 'My world'}',
      '${m['emoji'] ?? '🌍'}',
      '${m['theme'] ?? 'a custom world'}',
      [_hex(sky.isNotEmpty ? '${sky[0]}' : '', const Color(0xFFDDEBFF)), _hex(sky.length > 1 ? '${sky[1]}' : '', const Color(0xFFFFE3F1))],
      _hex('${m['ground'] ?? ''}', const Color(0xFFB8D8A8)),
      0,
      [
        for (final o in (m['objects'] as List? ?? const []))
          if (o is Map)
            WObj('${o['emoji'] ?? '⭐'}', '${o['en'] ?? ''}', '${o['ar'] ?? ''}', ((o['x'] as num?)?.toDouble() ?? 0.5).clamp(0.05, 0.95).toDouble(),
                ((o['y'] as num?)?.toDouble() ?? 0.5).clamp(0.1, 0.9).toDouble(),
                onEn: '${o['on'] ?? ''}'.isEmpty ? null : '${o['on']}', offEn: '${o['off'] ?? ''}'.isEmpty ? null : '${o['off']}'),
      ],
    );
  }

  static Map<String, dynamic> toJson(Zone z) => {
        'type': 'world',
        'id': z.id,
        'title': z.en,
        'title_ar': z.title,
        'emoji': z.emoji,
        'theme': z.theme,
        'sky': [for (final c in z.sky) c.toARGB32().toRadixString(16)],
        'ground': z.ground.toARGB32().toRadixString(16),
        'objects': [
          for (final o in z.objects) {'emoji': o.emoji, 'en': o.en, 'ar': o.ar, 'x': o.x, 'y': o.y, if (o.onEn != null) 'on': o.onEn, if (o.offEn != null) 'off': o.offEn},
        ],
      };

  static Future<List<Zone>> all() async {
    final p = await SharedPreferences.getInstance();
    try {
      return [for (final m in jsonDecode(p.getString(_k) ?? '[]') as List) fromJson(m as Map)];
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(Zone z) async {
    final list = (await all()).where((x) => x.id != z.id).toList()..insert(0, z);
    final p = await SharedPreferences.getInstance();
    await p.setString(_k, jsonEncode([for (final x in list.take(30)) toJson(x)]));
  }

  static Future<void> remove(String id) async {
    final list = (await all()).where((x) => x.id != id).toList();
    final p = await SharedPreferences.getInstance();
    await p.setString(_k, jsonEncode([for (final x in list) toJson(x)]));
  }
}

// ------------------------------------------------------------------ المشهد المجسّم
class Scene3D extends StatefulWidget {
  final Zone zone;
  final int visible; // عدد العناصر الظاهرة
  final Set<int> highlight, masked, hidden;
  final Map<int, bool> states;
  final void Function(int i)? onTap;
  final Map<int, String> bubbles;
  final double height;
  final bool walkers;
  const Scene3D({
    super.key,
    required this.zone,
    this.visible = 99,
    this.highlight = const {},
    this.masked = const {},
    this.hidden = const {},
    this.states = const {},
    this.onTap,
    this.bubbles = const {},
    this.height = 360,
    this.walkers = true,
  });
  @override
  State<Scene3D> createState() => _Scene3DState();
}

class _Scene3DState extends State<Scene3D> with SingleTickerProviderStateMixin {
  late final AnimationController anim = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
  double tilt = 0;

  @override
  void dispose() {
    anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final z = widget.zone;
    final dark = z.sky.first.computeLuminance() < 0.25;
    return GestureDetector(
      onHorizontalDragUpdate: (d) => setState(() => tilt = (tilt + d.delta.dx / 600).clamp(-0.25, 0.25)),
      onHorizontalDragEnd: (_) => setState(() => tilt = 0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: SizedBox(
          height: widget.height,
          child: LayoutBuilder(builder: (context, c) {
            final w = c.maxWidth, h = widget.height;
            return AnimatedBuilder(
              animation: anim,
              builder: (context, _) {
                final t = anim.value * 2 * math.pi;
                return Stack(clipBehavior: Clip.none, children: [
                  Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: z.sky)))),
                  // نجوم أو غيوم تتحرك
                  for (var k = 0; k < 4; k++)
                    Positioned(
                      left: ((k * 0.27 + anim.value * (0.3 + k * 0.1)) % 1.2 - 0.1) * w,
                      top: 10.0 + k * 18,
                      child: Opacity(opacity: 0.55, child: Text(dark ? '✨' : '☁️', style: TextStyle(fontSize: 20.0 + k * 4))),
                    ),
                  // الأرضية بمنظور مائل
                  Positioned(
                    left: -w * 0.25,
                    right: -w * 0.25,
                    top: h * 0.3,
                    bottom: -h * 0.15,
                    child: Transform(
                      alignment: Alignment.topCenter,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0016)
                        ..rotateX(1.0)
                        ..rotateZ(tilt),
                      child: CustomPaint(painter: _GroundPainter(z.ground, anim.value)),
                    ),
                  ),
                  // الشخصيات المتحركة (تمشي ذهابًا وإيابًا)
                  if (widget.walkers)
                    for (final (k, e) in const ['🚶', '🧍‍♀️'].indexed)
                      Builder(builder: (context) {
                        final p = (anim.value * (k == 0 ? 1 : 1.4) + k * 0.4) % 1;
                        final x = p < 0.5 ? p * 2 : 2 - p * 2;
                        return Positioned(
                          left: (0.08 + x * 0.8) * w + tilt * 120,
                          top: h * (0.82 - k * 0.07) + math.sin(t * 8 + k) * 2,
                          child: Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.diagonal3Values(p < 0.5 ? -1 : 1, 1, 1),
                            child: Text(e, style: const TextStyle(fontSize: 22)),
                          ),
                        );
                      }),
                  // العناصر: كلما نزلت كبرت (عمق)
                  for (final (i, o) in z.objects.indexed)
                    if (i < widget.visible && !widget.hidden.contains(i)) _obj(i, o, w, h, t),
                ]);
              },
            );
          }),
        ),
      ),
    );
  }

  Widget _obj(int i, WObj o, double w, double h, double t) {
    final depth = 0.7 + o.y * 0.65;
    final size = 40.0 * depth;
    final hl = widget.highlight.contains(i);
    final masked = widget.masked.contains(i);
    final on = widget.states[i] ?? true;
    final bob = math.sin(t * 3 + i) * 3;
    final dx = tilt * 220 * (o.y - 0.3);
    return Positioned(
      left: o.x * w - size / 2 + dx,
      top: h * (0.18 + o.y * 0.7) - size + bob,
      child: GestureDetector(
        onTap: widget.onTap == null ? null : () => widget.onTap!(i),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (widget.bubbles[i] != null)
            Container(
              margin: const EdgeInsets.only(bottom: 2),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6)]),
              child: Text(widget.bubbles[i]!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: MC.ink)),
            ),
          AnimatedScale(
            scale: hl ? 1.35 : 1,
            duration: const Duration(milliseconds: 250),
            child: Container(
              width: size + 14,
              height: size + 14,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hl ? MC.goldPale.withValues(alpha: 0.85) : Colors.white.withValues(alpha: 0.35),
                border: hl ? Border.all(color: MC.goldDeep, width: 3) : null,
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 8, offset: Offset(0, 6 * depth))],
              ),
              child: Opacity(
                opacity: o.hasState && !on ? 0.45 : 1,
                child: Text(masked ? '❓' : o.emoji, style: TextStyle(fontSize: size * 0.72)),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _GroundPainter extends CustomPainter {
  final Color color;
  final double t;
  _GroundPainter(this.color, this.t);
  @override
  void paint(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    canvas.drawRect(r, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color, Color.lerp(color, Colors.black, 0.25)!]).createShader(r));
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..strokeWidth = 2;
    const n = 10;
    for (var i = 0; i <= n; i++) {
      final x = s.width * i / n;
      canvas.drawLine(Offset(x, 0), Offset(x, s.height), line);
    }
    final off = (t * 4) % 1;
    for (var j = 0; j <= n; j++) {
      final y = s.height * ((j + off) / n);
      canvas.drawLine(Offset(0, y), Offset(s.width, y), line);
    }
  }

  @override
  bool shouldRepaint(covariant _GroundPainter o) => o.t != t || o.color != color;
}

// ------------------------------------------------------------------ بوابة العوالم
class WorldHub extends StatefulWidget {
  const WorldHub({super.key});
  @override
  State<WorldHub> createState() => _WorldHubState();
}

class _WorldHubState extends State<WorldHub> with SingleTickerProviderStateMixin {
  late final AnimationController anim = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  List<Zone> mine = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    anim.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final m = await WorldStore.all();
    if (mounted) setState(() => mine = m);
  }

  Future<void> _join() async {
    final ctrl = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Tx('ادخل عالم صديقك'),
        content: TextField(controller: ctrl, textCapitalization: TextCapitalization.characters, decoration: InputDecoration(hintText: tr('رمز من ٦ خانات'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Tx('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(c, ctrl.text.trim().toUpperCase()), child: const Tx('افتح')),
        ],
      ),
    );
    if (code == null || code.isEmpty || !mounted) return;
    if (!Cloud.signedIn) {
      snack(context, 'سجّل الدخول أولًا من «حسابي».');
      return;
    }
    try {
      final r = await Cloud.db.rpc('get_script', params: {'p_id': code});
      if (r is! Map || r['type'] != 'world') {
        if (mounted) snack(context, 'لم أجد عالمًا بهذا الرمز.');
        return;
      }
      final z = WorldStore.fromJson(r);
      await WorldStore.save(z);
      await _load();
      if (mounted) openPage(context, z.title, ZoneScreen(zone: z));
    } catch (e) {
      if (mounted) snack(context, Cloud.err(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return PageBody(children: [
      Panel(
        gradient: const LinearGradient(colors: [Color(0xFF2E9BEA), Color(0xFF7C5CFF)]),
        child: Row(children: [
          AnimatedBuilder(
            animation: anim,
            builder: (context, _) => Transform.rotate(angle: anim.value * 2 * math.pi, child: const Text('🌍', style: TextStyle(fontSize: 44))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Tx('عوالم مدى', style: display(22, color: Colors.white)),
              Tx('تجوّل في المشاهد، والمس الأشياء، ونفّذ المهام بالإنجليزية. تُفتح عوالم جديدة كلما زادت نقاطك (${s.xp}).',
                  style: const TextStyle(color: Colors.white, height: 1.5)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        ActionChip(
          avatar: const Text('🪄'),
          label: const Tx('ابنِ عالمك بالذكاء الاصطناعي', style: TextStyle(fontWeight: FontWeight.w800)),
          onPressed: () async {
            final z = await openPage<Zone>(context, 'ابنِ عالمك', const WorldBuilderScreen());
            await _load();
            if (z != null && context.mounted) openPage(context, z.title, ZoneScreen(zone: z));
          },
        ),
        ActionChip(avatar: const Text('🖼️'), label: const Tx('متحفك الخاص', style: TextStyle(fontWeight: FontWeight.w800)), onPressed: () => openPage(context, 'متحفك الخاص', const MuseumScreen())),
        ActionChip(avatar: const Text('👥'), label: const Tx('ادخل عالم صديق', style: TextStyle(fontWeight: FontWeight.w800)), onPressed: _join),
      ]),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (context, c) {
        final cols = c.maxWidth >= 900 ? 4 : c.maxWidth >= 560 ? 3 : 2;
        return GridView.count(
          crossAxisCount: cols,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.92,
          children: [for (final (i, z) in zones.indexed) _island(context, z, i, s.xp)],
        );
      }),
      if (mine.isNotEmpty) ...[
        const SizedBox(height: 14),
        const SectionTitle('عوالمك'),
        for (final z in mine)
          Card(
            child: ListTile(
              leading: Text(z.emoji, style: const TextStyle(fontSize: 28)),
              title: Text(z.title, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('${z.en} · ${z.objects.length} ${tr('عناصر')}'),
              onTap: () => openPage(context, z.title, ZoneScreen(zone: z)),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () async {
                  await WorldStore.remove(z.id);
                  _load();
                },
              ),
            ),
          ),
      ],
    ]);
  }

  Widget _island(BuildContext context, Zone z, int i, int xp) {
    final locked = xp < z.unlockXp;
    return AnimatedBuilder(
      animation: anim,
      builder: (context, child) => Transform.translate(offset: Offset(0, math.sin(anim.value * 2 * math.pi + i) * 4), child: child),
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.001)
          ..rotateX(0.12),
        child: Material(
          borderRadius: BorderRadius.circular(26),
          clipBehavior: Clip.antiAlias,
          elevation: 3,
          child: InkWell(
            onTap: locked ? () => snack(context, 'يُفتح هذا العالم عند ${z.unlockXp} نقطة. استمر!') : () => openPage(context, z.title, ZoneScreen(zone: z)),
            child: Container(
              decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [...z.sky, z.ground])),
              padding: const EdgeInsets.all(10),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(locked ? '🔒' : z.emoji, style: const TextStyle(fontSize: 46)),
                const SizedBox(height: 6),
                Tx(z.title, textAlign: TextAlign.center, maxLines: 2, style: TextStyle(fontWeight: FontWeight.w900, color: z.sky.first.computeLuminance() < 0.25 ? Colors.white : MC.ink)),
                Text(locked ? '${z.unlockXp} XP' : z.en,
                    style: TextStyle(fontSize: 12, color: z.sky.first.computeLuminance() < 0.25 ? Colors.white70 : MC.muted, fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ شاشة العالم
class ZoneScreen extends StatefulWidget {
  final Zone zone;
  const ZoneScreen({super.key, required this.zone});
  @override
  State<ZoneScreen> createState() => _ZoneScreenState();
}

class _ZoneScreenState extends State<ZoneScreen> {
  String mode = 'explore';
  final states = <int, bool>{};
  final bubbles = <int, String>{};
  Set<int> highlight = {}, masked = {}, hidden = {};
  // المهمة
  int diff = 1, okStreak = 0, done = 0, missionsOk = 0;
  List<int> mission = [];
  String feedback = '';
  // الذاكرة
  List<int> memSet = [];
  int? memAsk;
  bool memShowing = false;
  Timer? memTimer;
  // الراوي والموقف
  bool busy = false;
  String err = '';
  Map? narr, situ;
  int? situPick;
  bool showNarr = false;

  Zone get z => widget.zone;
  int get visible => z.id == 'city' ? cityVisible(AppScope.read(context).xp, z.objects.length) : z.objects.length;

  @override
  void dispose() {
    memTimer?.cancel();
    Voice.I.stopSpeaking();
    super.dispose();
  }

  void _setMode(String m) {
    memTimer?.cancel();
    setState(() {
      mode = m;
      bubbles.clear();
      highlight = {};
      masked = {};
      hidden = {};
      feedback = '';
      err = '';
    });
    if (m == 'mission') _newMission();
    if (m == 'memory') _newMemory();
  }

  // ---------------- استكشف
  void _explore(int i) {
    final o = z.objects[i];
    if (o.hasState) {
      final on = !(states[i] ?? true);
      setState(() {
        states[i] = on;
        bubbles[i] = '${on ? o.onEn : o.offEn}';
      });
      Voice.I.say(on ? o.onEn! : o.offEn!);
    } else {
      setState(() => bubbles[i] = '${o.en}\n${o.ar}');
      Voice.I.say('${o.en.startsWith(RegExp('[A-Z]')) ? '' : 'the '}${o.en}');
    }
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => bubbles.remove(i));
    });
  }

  // ---------------- المهمة (تعليمات متعددة العناصر وصعوبة تكيّفية)
  String _the(String en) => en.startsWith(RegExp('[A-Z]')) ? en : 'the $en';

  String get missionText {
    if (mission.isEmpty) return '';
    final names = [for (final i in mission) _the(z.objects[i].en)];
    if (names.length == 1) return 'Tap ${names.first}.';
    return 'Tap ${names.sublist(0, names.length - 1).join(', then ')}, and finally ${names.last}.';
  }

  void _newMission() {
    final pool = List.generate(visible, (i) => i)..shuffle(_rng);
    setState(() {
      mission = pool.take(math.min(diff, pool.length)).toList();
      done = 0;
      highlight = {};
      feedback = '';
    });
    Voice.I.say(missionText);
  }

  void _missionTap(int i) {
    if (mission.isEmpty) return;
    final want = mission[done];
    final s = AppScope.read(context);
    if (i == want) {
      setState(() {
        done++;
        highlight = {};
        bubbles[i] = '✓ ${z.objects[i].en}';
      });
      if (done >= mission.length) {
        okStreak++;
        missionsOk++;
        diff = nextDifficulty(diff, true, okStreak);
        if (okStreak >= 2) okStreak = 0;
        s.addXp(mission.length);
        setState(() => feedback = 'أحسنت! ✓ ${diff > mission.length ? 'المهمة التالية أصعب قليلًا.' : ''}');
        Future.delayed(const Duration(milliseconds: 1400), () {
          if (mounted && mode == 'mission') {
            bubbles.clear();
            _newMission();
          }
        });
      }
    } else {
      final got = z.objects[i], need = z.objects[want];
      okStreak = 0;
      diff = nextDifficulty(diff, false, 0);
      s.addMistake('vocab', got.en, need.en, '${got.ar} ≠ ${need.ar}');
      setState(() => feedback = 'هذا «${got.en}» (${got.ar}). المطلوب «${need.en}» (${need.ar}).');
      Voice.I.say('That is ${_the(got.en)}. Find ${_the(need.en)}.');
    }
  }

  // ---------------- الذاكرة المكانية
  void _newMemory() {
    final n = math.min(visible, 3 + diff);
    final pool = List.generate(visible, (i) => i)..shuffle(_rng);
    memSet = pool.take(n).toList();
    setState(() {
      hidden = {for (var i = 0; i < z.objects.length; i++) if (!memSet.contains(i)) i};
      masked = {};
      memAsk = null;
      memShowing = true;
      feedback = 'احفظ أماكن العناصر… (${5 + diff} ثوانٍ)';
    });
    memTimer?.cancel();
    memTimer = Timer(Duration(seconds: 5 + diff), () {
      if (!mounted) return;
      setState(() {
        masked = memSet.toSet();
        memShowing = false;
        memAsk = memSet[_rng.nextInt(memSet.length)];
        feedback = '';
      });
      Voice.I.say('Where was ${_the(z.objects[memAsk!].en)}?');
    });
  }

  void _memoryTap(int i) {
    if (memAsk == null || memShowing) return;
    final ok = i == memAsk;
    setState(() {
      masked = masked.difference({i, memAsk!});
      feedback = ok ? 'ذاكرة ممتازة! ✓' : 'لا، كان «${z.objects[memAsk!].en}» هنا ↑';
      highlight = {memAsk!};
    });
    if (ok) AppScope.read(context).addXp(2);
    okStreak = ok ? okStreak + 1 : 0;
    diff = nextDifficulty(diff, ok, okStreak);
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (mounted && mode == 'memory') {
        highlight = {};
        _newMemory();
      }
    });
  }

  // ---------------- الراوي
  Future<void> _narrate(String level) async {
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
      narr = null;
      showNarr = false;
    });
    try {
      final names = z.objects.take(visible).map((o) => o.en).join(', ');
      final r = await AiService(s.settings).askJson('''You are a narrator in an English-learning app. Describe this scene for a learner at CEFR ${level.toUpperCase()}.
Scene: ${z.theme}. Objects you can see: $names.
Write 4–6 sentences that describe where things are and what is happening (use prepositions and present continuous). Return ONLY JSON:
{"text_en":"the description","ar":"Modern Standard Arabic translation","words":[{"en":"useful word","ar":"meaning"}]}''');
      if (r is Map) {
        narr = r;
        s.addXp(2);
        s.track('world');
        Voice.I.say('${r['text_en'] ?? ''}');
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  // ---------------- موقف بنتائج (الفعل ونتيجته)
  Future<void> _situation() async {
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
      situ = null;
      situPick = null;
    });
    try {
      final r = await AiService(s.settings).askJson('''Create a short interactive situation in this place: ${z.theme}. Learner level CEFR ${(s.profile?.level ?? 'b1').toUpperCase()}.
Give a problem in 2 sentences and 3 possible actions; each action leads to a different consequence (one is clearly the best). Family friendly and safe.
Return ONLY JSON: {"situation_en":"...","situation_ar":"Arabic","options":[{"en":"action in English","best":true,"consequence_en":"what happens next","consequence_ar":"Arabic"}],"words":[{"en":"word","ar":"meaning"}]}''');
      if (r is Map) situ = r;
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _share() async {
    if (!Cloud.signedIn) {
      snack(context, 'سجّل الدخول أولًا من «حسابي» لتشارك عالمك.');
      return;
    }
    const abc = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = math.Random.secure();
    final code = List.generate(6, (_) => abc[r.nextInt(abc.length)]).join();
    try {
      await Cloud.db.from('shared_scripts').insert({'id': code, 'data': WorldStore.toJson(z)});
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: const Tx('رمز عالمك'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            SelectableText(code, style: display(34, color: MC.violet)),
            const SizedBox(height: 6),
            const Tx('صديقك يفتح «عوالم مدى» ← «ادخل عالم صديق» ويكتب الرمز.'),
          ]),
          actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Tx('تم'))],
        ),
      );
    } catch (e) {
      if (mounted) snack(context, Cloud.err(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final builtIn = zones.any((x) => x.id == z.id);
    return PageBody(children: [
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final (k, l) in const [('explore', '👆 استكشف'), ('mission', '🎯 مهمة'), ('memory', '🧠 ذاكرة الأماكن'), ('narrate', '🎙️ الراوي'), ('situation', '🔀 موقف ونتائجه')])
          ChoiceChip(label: Tx(l), selected: mode == k, onSelected: (_) => _setMode(k)),
        if (!builtIn) IconButton(tooltip: tr('شارك مع صديق'), onPressed: _share, icon: const Icon(Icons.group_add_rounded, color: MC.violet)),
      ]),
      const SizedBox(height: 10),
      if (mode == 'mission' && mission.isNotEmpty)
        Panel(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(child: En(missionText, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800))),
            SpeakButton(missionText),
            IconButton(
              tooltip: tr('تلميح'),
              onPressed: () => setState(() => highlight = {mission[done.clamp(0, mission.length - 1)]}),
              icon: const Icon(Icons.lightbulb_rounded, color: MC.goldDeep),
            ),
          ]),
        ),
      if (mode == 'memory' && memAsk != null)
        Panel(padding: const EdgeInsets.all(12), child: En('Where was ${_the(z.objects[memAsk!].en)}?', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
      const SizedBox(height: 8),
      Scene3D(
        zone: z,
        visible: visible,
        states: states,
        bubbles: bubbles,
        highlight: highlight,
        masked: masked,
        hidden: hidden,
        height: MediaQuery.sizeOf(context).height < 700 ? 300 : 380,
        onTap: switch (mode) {
          'mission' => _missionTap,
          'memory' => _memoryTap,
          _ => _explore,
        },
      ),
      const SizedBox(height: 8),
      if (feedback.isNotEmpty)
        Tx(feedback, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w800, color: feedback.contains('✓') ? MC.teal : MC.coral)),
      if (mode == 'explore')
        Muted(z.id == 'city' && visible < z.objects.length
            ? 'المس أي شيء لتسمع اسمه. اسحب يمينًا ويسارًا لتدوير المشهد. المدينة تكبر مع نقاطك: ${z.objects.length - visible} مبانٍ أخرى ستظهر قريبًا.'
            : 'المس أي شيء لتسمع اسمه، والأشياء التي تتغيّر حالتها (باب، مصباح…) تعلّمك فعلًا جديدًا. اسحب لتدوير المشهد.'),
      if (mode == 'mission') Muted('الصعوبة: $diff / 4 · مهام ناجحة: $missionsOk'),
      if (mode == 'narrate') ...[
        Wrap(spacing: 6, children: [
          for (final l in const ['a2', 'b1', 'b2', 'c1']) FilledButton.tonal(onPressed: busy ? null : () => _narrate(l), child: Text(l.toUpperCase())),
        ]),
        if (narr != null)
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Tx('🎙️ استمع أولًا، ثم أظهر النص', style: display(15)),
                const Spacer(),
                SpeakButton('${narr!['text_en']}'),
              ]),
              if (showNarr) ...[
                En('${narr!['text_en']}', style: const TextStyle(height: 1.6)),
                Text('${narr!['ar'] ?? ''}', style: const TextStyle(color: MC.muted, height: 1.6)),
                for (final w in (narr!['words'] as List? ?? const []).whereType<Map>()) En('• ${w['en']} — ${w['ar']}'),
              ] else
                TextButton(onPressed: () => setState(() => showNarr = true), child: const Tx('أظهر النص')),
            ]),
          ),
      ],
      if (mode == 'situation') ...[
        GradientButton(label: busy ? 'لحظة…' : (situ == null ? 'أعطني موقفًا' : 'موقف جديد'), icon: Icons.casino_rounded, onPressed: busy ? null : _situation),
        if (situ != null)
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              En('${situ!['situation_en']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              Text('${situ!['situation_ar'] ?? ''}', style: const TextStyle(color: MC.muted)),
              const SizedBox(height: 8),
              for (final (k, o) in (situ!['options'] as List? ?? const []).whereType<Map>().indexed) ...[
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    alignment: AlignmentDirectional.centerStart,
                    backgroundColor: situPick == null ? null : (o['best'] == true ? MC.teal.withValues(alpha: 0.15) : (situPick == k ? MC.coral.withValues(alpha: 0.12) : null)),
                  ),
                  onPressed: situPick != null
                      ? null
                      : () {
                          setState(() => situPick = k);
                          if (o['best'] == true) s.addXp(3);
                          Voice.I.say('${o['consequence_en'] ?? ''}');
                        },
                  child: En('${o['en']}'),
                ),
                if (situPick == k)
                  Panel(
                    color: o['best'] == true ? MC.tealSoft : MC.coralSoft,
                    padding: const EdgeInsets.all(10),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      En('→ ${o['consequence_en'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('${o['consequence_ar'] ?? ''}'),
                    ]),
                  ),
                const SizedBox(height: 6),
              ],
              for (final w in (situ!['words'] as List? ?? const []).whereType<Map>()) En('• ${w['en']} — ${w['ar']}', style: const TextStyle(color: MC.muted)),
            ]),
          ),
      ],
      if (busy) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
      ErrorText(err),
    ]);
  }
}

// ------------------------------------------------------------------ ابنِ عالمك (من وصف أو صورة)
class WorldBuilderScreen extends StatefulWidget {
  const WorldBuilderScreen({super.key});
  @override
  State<WorldBuilderScreen> createState() => _WorldBuilderScreenState();
}

class _WorldBuilderScreenState extends State<WorldBuilderScreen> {
  final desc = TextEditingController();
  List<int>? photo;
  bool busy = false;
  String err = '';
  int count = 10;

  Future<void> _pick() async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024, imageQuality: 75);
      if (x != null) {
        final b = await x.readAsBytes();
        setState(() => photo = b);
      }
    } catch (_) {}
  }

  Future<void> _build() async {
    if (desc.text.trim().isEmpty && photo == null) {
      setState(() => err = 'اكتب وصفًا للعالم أو اختر صورة.');
      return;
    }
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await AiService(s.settings).askJson('''Build a small interactive learning world for an English learner (CEFR ${(s.profile?.level ?? 'b1').toUpperCase()}).
${photo != null ? 'Base it on the attached photo (turn the real scene into a playful world).' : ''} ${desc.text.trim().isEmpty ? '' : 'Description: ${desc.text.trim()}'}
Choose exactly $count objects that fit the place, each shown as ONE emoji, with an English noun, its Arabic meaning, and a position x (0.05–0.95, left→right) and y (0.1–0.9, far→near) spread across the scene without overlapping.
For 2 or 3 objects that can change state, add "on" and "off" sentences (e.g. "The tap is running." / "The tap is turned off.").
Return ONLY JSON: {"title":"English title","title_ar":"Arabic title","emoji":"one emoji","theme":"short English description of the place","sky":["RRGGBB","RRGGBB"],"ground":"RRGGBB",
"objects":[{"emoji":"🌳","en":"tree","ar":"شجرة","x":0.2,"y":0.4}]}
Use soft pastel colours for sky and ground. Family friendly only.''', image: photo);
      if (r is Map) {
        final z = WorldStore.fromJson(r);
        if (z.objects.length < 3) throw Exception('لم يكتمل العالم. حاول مرة أخرى.');
        await WorldStore.save(z);
        s.addXp(5);
        s.track('world');
        if (mounted) Navigator.pop(context, z);
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    desc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Tx('صِف عالمًا، أو اختر صورة مكان حقيقي، وسيحوّله سُهيل إلى مشهد تفاعلي بمفرداته ومهامه.', style: display(15)),
            const SizedBox(height: 10),
            TextField(
              controller: desc,
              maxLines: 3,
              decoration: InputDecoration(labelText: tr('وصف العالم'), hintText: tr('سوق شعبي في القاهرة، مطبخ مطعم، حديقة حيوانات…'), border: const OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            Row(children: [
              OutlinedButton.icon(onPressed: _pick, icon: const Icon(Icons.photo_library_rounded), label: Tx(photo == null ? 'من صورة (اختياري)' : 'تم اختيار صورة ✓')),
              const Spacer(),
              const Tx('العناصر:'),
              DropdownButton<int>(value: count, items: [for (final n in const [6, 8, 10, 12]) DropdownMenuItem(value: n, child: Text('$n'))], onChanged: (v) => setState(() => count = v ?? 10)),
            ]),
            const SizedBox(height: 10),
            GradientButton(label: busy ? 'سُهيل يبني…' : 'ابنِ العالم', icon: Icons.auto_awesome_rounded, onPressed: busy ? null : _build),
          ]),
        ),
        ErrorText(err),
      ]);
}

// ------------------------------------------------------------------ متحفك الافتراضي
class MuseumScreen extends StatefulWidget {
  const MuseumScreen({super.key});
  @override
  State<MuseumScreen> createState() => _MuseumScreenState();
}

class _MuseumScreenState extends State<MuseumScreen> {
  static const _k = 'mada_museum';
  List<Map<String, dynamic>> items = [];
  final page = PageController(viewportFraction: 0.78);
  double pos = 0;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    page.addListener(() => setState(() => pos = page.page ?? 0));
    _load();
  }

  @override
  void dispose() {
    page.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    try {
      final l = [for (final m in jsonDecode(p.getString(_k) ?? '[]') as List) Map<String, dynamic>.from(m as Map)];
      if (mounted) setState(() => items = l);
    } catch (_) {}
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_k, jsonEncode(items));
  }

  Future<void> _add() async {
    if (items.length >= 8) {
      snack(context, 'المتحف يتّسع لثماني قطع. احذف قطعة أولًا.');
      return;
    }
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 480, maxHeight: 480, imageQuality: 60);
      if (x == null || !mounted) return;
      final b = await x.readAsBytes();
      final title = TextEditingController(), desc = TextEditingController();
      if (!mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Tx('قطعة جديدة'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: title, textDirection: TextDirection.ltr, decoration: InputDecoration(labelText: tr('اسم القطعة بالإنجليزية'))),
            TextField(controller: desc, maxLines: 3, textDirection: TextDirection.ltr, decoration: InputDecoration(labelText: tr('اكتب وصفها بالإنجليزية'))),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Tx('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Tx('أضف')),
          ],
        ),
      );
      if (ok != true || !mounted) return;
      final s = AppScope.read(context);
      setState(() => busy = true);
      var fixed = desc.text.trim();
      var note = '';
      try {
        final r = await AiService(s.settings).askJson('''A learner wrote a museum label for their own photo. Title: "${title.text.trim()}". Label: "${desc.text.trim()}".
Correct the English gently and make it sound like a real museum label (2–3 sentences), keeping their ideas. Return ONLY JSON: {"label":"improved label","note_ar":"one short note in Modern Standard Arabic about their main mistake or a compliment"}''', quick: true);
        if (r is Map) {
          fixed = '${r['label'] ?? fixed}';
          note = '${r['note_ar'] ?? ''}';
        }
      } catch (_) {}
      items.add({'img': base64Encode(b), 'title': title.text.trim(), 'mine': desc.text.trim(), 'label': fixed, 'note': note});
      await _save();
      s.addXp(3);
      if (mounted) setState(() => busy = false);
    } catch (_) {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        const Panel(color: MC.tealSoft, child: Tx('اجمع صورك في متحف خاص بك، واكتب بطاقة كل قطعة بالإنجليزية، فيصحّحها سُهيل كأنها بطاقة متحف حقيقية.')),
        const SizedBox(height: 10),
        GradientButton(label: busy ? 'لحظة…' : 'أضف قطعة', icon: Icons.add_photo_alternate_rounded, onPressed: busy ? null : _add),
        const SizedBox(height: 12),
        if (items.isEmpty)
          const Panel(child: Muted('متحفك فارغ. أضف أول صورة!'))
        else
          SizedBox(
            height: 470,
            child: PageView.builder(
              controller: page,
              itemCount: items.length,
              itemBuilder: (context, i) {
                final d = (i - pos).clamp(-1.0, 1.0);
                final it = items[i];
                return Transform(
                  alignment: d > 0 ? Alignment.centerRight : Alignment.centerLeft,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0015)
                    ..rotateY(-d * 0.55),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Panel(
                      color: const Color(0xFFFFFBF2),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Container(
                          decoration: BoxDecoration(border: Border.all(color: const Color(0xFFC9A227), width: 6), borderRadius: BorderRadius.circular(6)),
                          child: Image.memory(base64Decode('${it['img']}'), height: 220, fit: BoxFit.cover),
                        ),
                        const SizedBox(height: 8),
                        En('${it['title']}', style: display(18)),
                        En('${it['label']}', style: const TextStyle(height: 1.5)),
                        if ('${it['note'] ?? ''}'.isNotEmpty) Text('💡 ${it['note']}', style: const TextStyle(color: MC.muted, fontSize: 13)),
                        const Spacer(),
                        Row(children: [
                          SpeakButton('${it['title']}. ${it['label']}'),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () async {
                              setState(() => items.removeAt(i));
                              await _save();
                            },
                          ),
                        ]),
                      ]),
                    ),
                  ),
                );
              },
            ),
          ),
      ]);
}
