import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ai.dart';
import '../cloud.dart';
import '../diff.dart';
import '../state.dart';
import '../theater_data.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';
import 'listen_speak.dart' show SpeechCapture;

// =====================================================================
// 🎭 مسرح مدى: اختر دورك، وسُهيل يمثّل بقية الأدوار بأصوات مختلفة
// =====================================================================

const _tones = [1.0, 1.35, 0.8, 1.18, 0.92];
const _kMine = 'mada_scripts', _kStats = 'mada_theater';

class TheaterStore {
  static Future<List<Script>> mine() async {
    final p = await SharedPreferences.getInstance();
    try {
      return [for (final m in jsonDecode(p.getString(_kMine) ?? '[]') as List) Script.fromJson(m as Map)];
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(Script s) async {
    final list = (await mine()).where((x) => x.id != s.id).toList()..insert(0, s);
    final p = await SharedPreferences.getInstance();
    await p.setString(_kMine, jsonEncode([for (final x in list.take(40)) x.toJson()]));
  }

  static Future<void> remove(String id) async {
    final list = (await mine()).where((x) => x.id != id).toList();
    final p = await SharedPreferences.getInstance();
    await p.setString(_kMine, jsonEncode([for (final x in list) x.toJson()]));
  }

  /// {n: عدد العروض, best: {id: أفضل درجة}}
  static Future<Map<String, dynamic>> stats() async {
    final p = await SharedPreferences.getInstance();
    try {
      return Map<String, dynamic>.from(jsonDecode(p.getString(_kStats) ?? '{}') as Map);
    } catch (_) {
      return {};
    }
  }

  static Future<void> record(String id, int score) async {
    final s = await stats();
    final best = Map<String, dynamic>.from((s['best'] as Map?) ?? {});
    if (score > ((best[id] as num?) ?? 0)) best[id] = score;
    final p = await SharedPreferences.getInstance();
    await p.setString(_kStats, jsonEncode({'n': ((s['n'] as num?) ?? 0) + 1, 'best': best}));
  }
}

/// إخفاء تدريجي للكلمات حتى تحفظ دورك (0: كامل … 3: مخفي كليًا)
String maskLine(String en, int level, int seed) {
  if (level <= 0) return en;
  if (level >= 3) return '( … )';
  final words = en.split(' ');
  return [
    for (final (i, w) in words.indexed) (((seed * 31 + i * 17) % 3) < level && w.length > 2) ? '_' * math.min(w.length, 6) : w,
  ].join(' ');
}

/// ألقاب الممثل حسب عدد العروض
String actorTitle(int n) => n >= 25 ? 'نجم مسرح مدى 🌟' : n >= 10 ? 'ممثل محترف 🎭' : n >= 5 ? 'ممثل مدى 🎬' : 'ممثل مبتدئ';

// ------------------------------------------------------------------ المعرض
class TheaterHub extends StatefulWidget {
  const TheaterHub({super.key});
  @override
  State<TheaterHub> createState() => _TheaterHubState();
}

class _TheaterHubState extends State<TheaterHub> {
  String kind = 'dialogue';
  List<Script> mine = [];
  Map<String, dynamic> stats = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final m = await TheaterStore.mine();
    final s = await TheaterStore.stats();
    if (mounted) {
      setState(() {
        mine = m;
        stats = s;
      });
    }
  }

  Future<void> _open(Script s) async {
    await openPage(context, s.titleAr.isEmpty ? s.title : s.titleAr, ScriptScreen(script: s));
    _load();
  }

  Future<void> _join() async {
    final ctrl = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Tx('انضم إلى مسرحية صديقك'),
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
      if (r == null) {
        if (mounted) snack(context, 'لم أجد مسرحية بهذا الرمز.');
        return;
      }
      final s = Script.fromJson(Map<String, dynamic>.from(r as Map), kind: 'mine');
      await TheaterStore.save(Script(s.id, s.title, s.titleAr, s.level, 'mine', s.emoji, s.lines));
      if (mounted) _open(s);
    } catch (e) {
      if (mounted) snack(context, Cloud.err(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = (stats['n'] as num?)?.toInt() ?? 0;
    final best = (stats['best'] as Map?) ?? {};
    final list = kind == 'mine' ? mine : builtInScripts.where((s) => s.kind == kind).toList();
    return PageBody(children: [
      Panel(
        gradient: const LinearGradient(colors: [Color(0xFF6A3FD8), Color(0xFFFF5FA8)]),
        child: Row(children: [
          const Text('🎭', style: TextStyle(fontSize: 42)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Tx(actorTitle(n), style: display(20, color: Colors.white)),
              Tx('عروضك: $n${n < 5 ? ' — شارة «ممثل مدى» بعد ${5 - n} عروض' : ''}', style: const TextStyle(color: Colors.white)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        _action('✍️', 'ألّف مسرحيتك', () async {
          final s = await openPage<Script>(context, 'ألّف مسرحيتك', const AuthorScreen());
          await _load();
          if (s != null && mounted) _open(s);
        }),
        _action('🎲', 'ارتجال مع سُهيل', () => openPage(context, 'ارتجال', const ImprovScreen())),
        _action('😄', 'التمثيل بالمشاعر', () => openPage(context, 'التمثيل بالمشاعر', const EmotionScreen())),
        _action('👥', 'انضم بالرمز', _join),
      ]),
      const SizedBox(height: 12),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final k in kindAr.keys) ChoiceChip(label: Tx(kindAr[k]!), selected: kind == k, onSelected: (_) => setState(() => kind = k)),
      ]),
      const SizedBox(height: 10),
      if (list.isEmpty) const Panel(child: Muted('لا توجد مسرحيات هنا بعد. اضغط «ألّف مسرحيتك» أو انضم برمز صديقك.')),
      for (final s in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            child: ListTile(
              onTap: () => _open(s),
              leading: Text(s.emoji, style: const TextStyle(fontSize: 30)),
              title: Text(s.titleAr.isEmpty ? s.title : s.titleAr, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('${s.title} · ${s.level.toUpperCase()} · ${s.roles.length} ${tr('أدوار')}', textDirection: TextDirection.ltr),
              trailing: best[s.id] != null
                  ? Chip(label: Text('${best[s.id]}%'), backgroundColor: MC.tealSoft)
                  : (s.kind == 'mine'
                      ? IconButton(
                          icon: const Icon(Icons.delete_outline_rounded),
                          onPressed: () async {
                            await TheaterStore.remove(s.id);
                            _load();
                          })
                      : const Icon(Icons.chevron_left_rounded)),
            ),
          ),
        ),
    ]);
  }

  Widget _action(String e, String t, VoidCallback f) => ActionChip(
        avatar: Text(e),
        label: Tx(t, style: const TextStyle(fontWeight: FontWeight.w800)),
        onPressed: f,
      );
}

// ------------------------------------------------------------------ تمثيل سكريبت
class ScriptScreen extends StatefulWidget {
  final Script script;
  const ScriptScreen({super.key, required this.script});
  @override
  State<ScriptScreen> createState() => _ScriptScreenState();
}

class _ScriptScreenState extends State<ScriptScreen> {
  late final roles = widget.script.roles;
  late String me = roles.length > 1 ? roles[1] : roles.first;
  int hide = 0, cur = -1;
  bool running = false, listening = false, showAr = false;
  final scores = <int, double>{};
  final delays = <int>[];
  String heard = '';
  Completer<void>? _wait;
  Map<String, num>? result;

  List<ScriptLine> get lines => widget.script.lines;

  double _tone(String role) => _tones[roles.indexOf(role) % _tones.length];

  @override
  void dispose() {
    running = false;
    Voice.I.stopSpeaking();
    Voice.I.stopListening();
    super.dispose();
  }

  Future<void> _listenAll() async {
    setState(() {
      running = true;
      result = null;
    });
    for (var i = 0; i < lines.length && running && mounted; i++) {
      setState(() => cur = i);
      if (!lines[i].isScene) await Voice.I.sayWith(lines[i].en, tone: _tone(lines[i].role));
      await Future.delayed(const Duration(milliseconds: 350));
    }
    if (mounted) {
      setState(() {
        running = false;
        cur = -1;
      });
    }
  }

  Future<void> _perform() async {
    setState(() {
      running = true;
      scores.clear();
      delays.clear();
      result = null;
    });
    for (var i = 0; i < lines.length && running && mounted; i++) {
      final l = lines[i];
      setState(() {
        cur = i;
        heard = '';
      });
      if (l.isScene) {
        await Future.delayed(const Duration(milliseconds: 900));
      } else if (l.role != me) {
        await Voice.I.sayWith(l.en, tone: _tone(l.role));
        await Future.delayed(const Duration(milliseconds: 250));
      } else {
        await _myLine(i, l);
      }
    }
    if (!mounted || !running) return;
    _finish();
  }

  Future<void> _myLine(int i, ScriptLine l) async {
    _wait = Completer<void>();
    if (!Voice.I.micSupported) {
      setState(() => listening = true);
      await _wait!.future; // زر «قلتها»
      setState(() => listening = false);
      return;
    }
    final sw = Stopwatch()..start();
    int? first;
    setState(() => listening = true);
    final words = l.en.split(' ').length;
    final ok = await Voice.I.listen(
      listenFor: Duration(seconds: 5 + (words * 0.7).round()),
      pauseFor: const Duration(seconds: 2),
      onText: (x, fin) {
        if (x.trim().isNotEmpty) first ??= sw.elapsedMilliseconds;
        if (mounted) setState(() => heard = x);
        if (fin && !(_wait?.isCompleted ?? true)) _wait!.complete();
      },
      onStop: () {
        if (!(_wait?.isCompleted ?? true)) _wait!.complete();
      },
    );
    if (!ok) {
      if (!(_wait?.isCompleted ?? true)) _wait!.complete();
    }
    await _wait!.future;
    await Voice.I.stopListening();
    if (!mounted) return;
    final d = compareText(l.en, heard);
    scores[i] = d.score;
    delays.add(first ?? sw.elapsedMilliseconds);
    setState(() => listening = false);
    if (d.score < 0.5 && heard.isNotEmpty) await Voice.I.say(l.en); // يسمعك السطر الصحيح
    await Future.delayed(const Duration(milliseconds: 300));
  }

  void _finish() {
    final pron = scores.isEmpty ? 0.0 : scores.values.reduce((a, b) => a + b) / scores.length * 100;
    final avgDelay = delays.isEmpty ? 0 : delays.reduce((a, b) => a + b) / delays.length;
    final timing = (100 - ((avgDelay - 800) / 40)).clamp(0, 100).toDouble();
    final memory = hide * 100 / 3;
    final total = scores.isEmpty ? (40 + memory * 0.6) : pron * 0.6 + timing * 0.25 + memory * 0.15;
    setState(() {
      running = false;
      cur = -1;
      result = {'pron': pron.round(), 'timing': timing.round(), 'memory': memory.round(), 'total': total.round()};
    });
    final s = AppScope.read(context);
    s.addXp(10);
    s.track('theater');
    if (scores.isNotEmpty) s.logSkill('speak', pron.round(), 'theater');
    TheaterStore.record(widget.script.id, total.round());
  }

  Future<void> _share() async {
    if (!Cloud.signedIn) {
      snack(context, 'سجّل الدخول أولًا من «حسابي» لتشارك المسرحية.');
      return;
    }
    const abc = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = math.Random.secure();
    final code = List.generate(6, (_) => abc[r.nextInt(abc.length)]).join();
    try {
      await Cloud.db.from('shared_scripts').insert({'id': code, 'data': widget.script.toJson()});
      if (!mounted) return;
      final msg = '🎭 ${tr('مثّل معي مسرحية في تطبيق مدى!')}\n${widget.script.title}\n${tr('افتح «مسرح مدى» ← «انضم بالرمز» واكتب:')} $code';
      await showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: const Tx('رمز المسرحية'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            SelectableText(code, style: display(34, color: MC.violet)),
            const SizedBox(height: 8),
            const Tx('صديقك يفتح «مسرح مدى» ← «انضم بالرمز»، ويختار دورًا غير دورك. كلٌّ يتدرّب من هاتفه، وسُهيل يقرأ الأدوار الأخرى.'),
          ]),
          actions: [
            TextButton(onPressed: () => Share.share(msg), child: const Tx('أرسل الرمز')),
            FilledButton(onPressed: () => Navigator.pop(c), child: const Tx('تم')),
          ],
        ),
      );
    } catch (e) {
      if (mounted) snack(context, Cloud.err(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final sc = widget.script;
    return PageBody(children: [
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Text(sc.emoji, style: const TextStyle(fontSize: 34)),
            const SizedBox(width: 10),
            Expanded(child: En(sc.title, style: display(20))),
            IconButton(tooltip: tr('شارك مع صديق'), onPressed: _share, icon: const Icon(Icons.group_add_rounded, color: MC.violet)),
          ]),
          const SizedBox(height: 8),
          const Tx('دورك:', style: TextStyle(fontWeight: FontWeight.w800)),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final r in roles) ChoiceChip(label: Text(r), selected: me == r, onSelected: running ? null : (_) => setState(() => me = r)),
          ]),
          const SizedBox(height: 8),
          const Tx('إخفاء السطور (للحفظ):', style: TextStyle(fontWeight: FontWeight.w800)),
          Wrap(spacing: 6, children: [
            for (final (k, lbl) in const ['كامل', 'ثلث', 'ثلثان', 'مخفي'].indexed)
              ChoiceChip(label: Tx(lbl), selected: hide == k, onSelected: running ? null : (_) => setState(() => hide = k)),
          ]),
          SwitchListTile(contentPadding: EdgeInsets.zero, value: showAr, onChanged: (v) => setState(() => showAr = v), title: const Tx('أظهر الترجمة')),
          if (!Voice.I.micSupported) const Muted('على ويندوز: قل سطرك بصوت عالٍ ثم اضغط «قلتها».'),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(
              child: GradientButton(
                label: running ? 'أوقف' : 'مثّل دوري',
                icon: running ? Icons.stop_rounded : Icons.theater_comedy_rounded,
                onPressed: () {
                  if (running) {
                    setState(() => running = false);
                    Voice.I.stopSpeaking();
                    Voice.I.stopListening();
                    if (!(_wait?.isCompleted ?? true)) _wait!.complete();
                  } else {
                    _perform();
                  }
                },
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(onPressed: running ? null : _listenAll, icon: const Icon(Icons.headphones_rounded), label: const Tx('استمع كاملة')),
          ]),
        ]),
      ),
      if (result != null) ...[
        const SizedBox(height: 10),
        Panel(
          color: MC.tealSoft,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Tx('👏 تقييم الأداء: ${result!['total']}%', style: display(20)),
            const SizedBox(height: 6),
            Tx('🗣️ النطق: ${result!['pron']}%   ⏱️ التوقيت: ${result!['timing']}%   🧠 الحفظ: ${result!['memory']}%'),
            const SizedBox(height: 4),
            Tx((result!['total'] ?? 0) >= 80 ? 'أداء مسرحي رائع! جرّب مستوى إخفاء أعلى.' : 'جيد! أعد المشهد، أو اسمعه كاملًا أولًا ثم مثّل.'),
          ]),
        ),
      ],
      const SizedBox(height: 10),
      for (final (i, l) in lines.indexed) _line(i, l),
    ]);
  }

  Widget _line(int i, ScriptLine l) {
    if (l.isScene) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(children: [
          En(l.en, textAlign: TextAlign.center, style: const TextStyle(fontStyle: FontStyle.italic, color: MC.muted, fontWeight: FontWeight.w700)),
          if (showAr && l.ar.isNotEmpty) Text(l.ar, textAlign: TextAlign.center, style: const TextStyle(color: MC.muted)),
        ]),
      );
    }
    final mine = l.role == me;
    final active = i == cur;
    final sc = scores[i];
    final text = mine ? maskLine(l.en, hide, i) : l.en;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: active ? (mine ? MC.coralSoft : MC.tealSoft) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: active ? (mine ? MC.coral : MC.teal) : MC.line, width: active ? 2 : 1),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Text(mine ? '${l.role} (${tr('أنت')})' : l.role, style: TextStyle(fontWeight: FontWeight.w900, color: mine ? MC.coral : MC.violet)),
            const Spacer(),
            if (sc != null) Text('${(sc * 100).round()}%', style: TextStyle(fontWeight: FontWeight.w900, color: sc >= 0.7 ? MC.teal : MC.coral)),
            if (!mine) InkWell(onTap: () => Voice.I.sayWith(l.en, tone: _tone(l.role)), child: const Icon(Icons.volume_up_rounded, size: 20, color: MC.teal)),
          ]),
          const SizedBox(height: 4),
          En(active && mine && hide > 0 && sc != null ? l.en : text, style: const TextStyle(fontSize: 16, height: 1.5)),
          if (showAr && l.ar.isNotEmpty) Text(l.ar, style: const TextStyle(color: MC.muted, fontSize: 13)),
          if (active && mine && listening) ...[
            const SizedBox(height: 6),
            if (Voice.I.micSupported)
              Row(children: [
                const Icon(Icons.mic_rounded, color: MC.coral),
                const SizedBox(width: 6),
                Expanded(child: En(heard.isEmpty ? '…' : heard, style: const TextStyle(color: MC.muted))),
              ])
            else
              FilledButton(
                onPressed: () {
                  if (!(_wait?.isCompleted ?? true)) _wait!.complete();
                },
                child: const Tx('قلتها ✓'),
              ),
          ],
        ]),
      ),
    );
  }
}

// ------------------------------------------------------------------ ألّف مسرحيتك
class AuthorScreen extends StatefulWidget {
  const AuthorScreen({super.key});
  @override
  State<AuthorScreen> createState() => _AuthorScreenState();
}

class _AuthorScreenState extends State<AuthorScreen> {
  final place = TextEditingController(), idea = TextEditingController();
  int chars = 2, scenes = 2;
  String genre = 'كوميدي';
  bool busy = false;
  String err = '';
  static const genres = {'كوميدي': 'comedy', 'دراما': 'drama', 'غموض': 'mystery', 'مغامرة': 'adventure', 'رومانسي (لطيف)': 'light romance', 'خيال علمي': 'science fiction'};

  Future<void> _make() async {
    final s = AppScope.read(context);
    final level = s.profile?.level ?? 'b1';
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await AiService(s.settings).askJson('''Write an original short ${genres[genre]} play for an Arab learner of English at CEFR ${level.toUpperCase()}.
Setting: ${place.text.trim().isEmpty ? 'choose an interesting everyday place' : place.text.trim()}. ${idea.text.trim().isEmpty ? '' : 'Idea: ${idea.text.trim()}.'}
Exactly $chars characters with short English first names, $scenes scenes, 14–22 lines in total. Each line one or two sentences, natural and level-appropriate, family friendly.
Return ONLY JSON: {"title":"English title","title_ar":"Arabic title","emoji":"one emoji","lines":[{"r":"_","en":"Scene 1 — place","ar":"Arabic"},{"r":"Name","en":"English line","ar":"Modern Standard Arabic translation"}]}
Use "r":"_" only for scene headings.''');
      if (r is Map) {
        final sc = Script.fromJson({...Map<String, dynamic>.from(r), 'id': 'my${DateTime.now().millisecondsSinceEpoch}', 'level': level, 'kind': 'mine'});
        if (sc.roles.isEmpty) throw Exception('لم تصل المسرحية كاملة. حاول مرة أخرى.');
        await TheaterStore.save(sc);
        s.addXp(3);
        if (mounted) Navigator.pop(context, sc);
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    place.dispose();
    idea.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Tx('اختر، ويكتب سُهيل مسرحية على مقاس مستواك.', style: display(16)),
            const SizedBox(height: 10),
            TextField(controller: place, decoration: InputDecoration(labelText: tr('المكان (اختياري)'), hintText: tr('مستشفى، سفينة، مطعم…'), border: const OutlineInputBorder())),
            const SizedBox(height: 8),
            TextField(controller: idea, decoration: InputDecoration(labelText: tr('فكرة (اختياري)'), border: const OutlineInputBorder())),
            const SizedBox(height: 10),
            const Tx('النوع:', style: TextStyle(fontWeight: FontWeight.w800)),
            Wrap(spacing: 6, runSpacing: 6, children: [for (final g in genres.keys) ChoiceChip(label: Tx(g), selected: genre == g, onSelected: (_) => setState(() => genre = g))]),
            const SizedBox(height: 8),
            const Tx('عدد الشخصيات:', style: TextStyle(fontWeight: FontWeight.w800)),
            Wrap(spacing: 6, children: [for (final n in const [2, 3, 4]) ChoiceChip(label: Text('$n'), selected: chars == n, onSelected: (_) => setState(() => chars = n))]),
            const SizedBox(height: 8),
            const Tx('عدد المشاهد:', style: TextStyle(fontWeight: FontWeight.w800)),
            Wrap(spacing: 6, children: [for (final n in const [1, 2, 3]) ChoiceChip(label: Text('$n'), selected: scenes == n, onSelected: (_) => setState(() => scenes = n))]),
            const SizedBox(height: 12),
            GradientButton(label: busy ? 'سُهيل يكتب…' : 'اكتب المسرحية', icon: Icons.auto_awesome_rounded, onPressed: busy ? null : _make),
          ]),
        ),
        ErrorText(err),
      ]);
}

// ------------------------------------------------------------------ ارتجال
class ImprovScreen extends StatefulWidget {
  const ImprovScreen({super.key});
  @override
  State<ImprovScreen> createState() => _ImprovScreenState();
}

class _ImprovScreenState extends State<ImprovScreen> {
  late String scene = improvScenes[math.Random().nextInt(improvScenes.length)];
  final turns = <(bool, String, String)>[]; // (سُهيل؟, النص, تصحيح)
  bool busy = false;
  String err = '';
  int round = 0;
  Map? summary;
  final typed = TextEditingController();

  String get _history => turns.map((t) => '${t.$1 ? 'Suhail' : 'Learner'}: ${t.$2}').join('\n');

  Future<void> _ai({String? user}) async {
    final s = AppScope.read(context);
    if (user != null && user.trim().isNotEmpty) turns.add((false, user.trim(), ''));
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await AiService(s.settings).askJson('''We are doing an improvised scene (improv) to practise spoken English. Learner level: CEFR ${(s.profile?.level ?? 'b1').toUpperCase()}.
Scene: $scene
You play your character (Suhail) — stay in character, be fun, keep each reply to 1–2 short sentences, and always leave the learner something to react to.
Conversation so far:
${_history.isEmpty ? '(start the scene now)' : _history}
Return ONLY JSON: {"reply":"your next line in English","fix":"if the learner's last line had a mistake, the corrected line; otherwise empty"}''', quick: true);
      if (r is Map) {
        if (turns.isNotEmpty && !turns.last.$1 && '${r['fix'] ?? ''}'.trim().isNotEmpty) {
          final last = turns.removeLast();
          turns.add((false, last.$2, '${r['fix']}'));
        }
        final reply = '${r['reply'] ?? ''}';
        turns.add((true, reply, ''));
        Voice.I.sayWith(reply, tone: 1.1);
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          round++;
        });
      }
    }
  }

  Future<void> _end() async {
    final s = AppScope.read(context);
    setState(() => busy = true);
    try {
      final r = await AiService(s.settings).askJson('''Evaluate the learner's spoken English in this improv scene.
Scene: $scene
$_history
Return ONLY JSON: {"score":0-100,"feedback_ar":"three sentences in Modern Standard Arabic: creativity, fluency, accuracy","best_line":"the learner's best line"}''');
      if (r is Map) {
        summary = r;
        s.addXp(8);
        s.track('theater');
        s.logSkill('speak', (r['score'] as num?)?.round() ?? 50, 'improv');
        TheaterStore.record('improv', (r['score'] as num?)?.round() ?? 50);
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    typed.dispose();
    Voice.I.stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        Panel(
          color: MC.tealSoft,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Tx('🎲 ارتجال: لا يوجد سكريبت! سُهيل يبدأ المشهد وأنت تكمل كما تشاء.', style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            En(scene, style: const TextStyle(fontWeight: FontWeight.w700)),
            if (turns.isEmpty)
              TextButton(
                onPressed: () => setState(() => scene = improvScenes[(improvScenes.indexOf(scene) + 1) % improvScenes.length]),
                child: const Tx('مشهد آخر'),
              ),
          ]),
        ),
        const SizedBox(height: 10),
        for (final t in turns)
          Align(
            alignment: t.$1 ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
            child: Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(12),
              constraints: const BoxConstraints(maxWidth: 520),
              decoration: BoxDecoration(color: t.$1 ? Colors.white : MC.coralSoft, borderRadius: BorderRadius.circular(18)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                En(t.$2),
                if (t.$3.isNotEmpty) En('✓ ${t.$3}', style: const TextStyle(color: MC.teal, fontWeight: FontWeight.w700, fontSize: 13)),
              ]),
            ),
          ),
        ErrorText(err),
        if (busy) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
        if (!busy && summary == null) ...[
          if (turns.isEmpty)
            GradientButton(label: 'ابدأ المشهد', icon: Icons.play_arrow_rounded, onPressed: () => _ai())
          else ...[
            SpeechCapture(key: ValueKey(round), seconds: 25, onDone: (x, _) => _ai(user: x), startLabel: 'ردّ بصوتك'),
            if (turns.length >= 6) TextButton(onPressed: _end, child: const Tx('أنهِ المشهد وقيّمني')),
          ],
        ],
        if (summary != null)
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Tx('التقييم: ${summary!['score']}%', style: display(20)),
              const SizedBox(height: 6),
              Text('${summary!['feedback_ar'] ?? ''}', style: const TextStyle(height: 1.6)),
              if ('${summary!['best_line'] ?? ''}'.isNotEmpty) En('⭐ ${summary!['best_line']}', style: const TextStyle(color: MC.teal, fontWeight: FontWeight.w700)),
            ]),
          ),
      ]);
}

// ------------------------------------------------------------------ التمثيل بالمشاعر
class EmotionScreen extends StatefulWidget {
  const EmotionScreen({super.key});
  @override
  State<EmotionScreen> createState() => _EmotionScreenState();
}

class _EmotionScreenState extends State<EmotionScreen> {
  int line = 0, emo = 0, round = 0;
  int? stars;
  double? acc;

  @override
  void dispose() {
    Voice.I.stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = emotions[emo];
    return PageBody(children: [
      const Panel(color: MC.tealSoft, child: Tx('السطر نفسه بمشاعر مختلفة. استمع إلى سُهيل، ثم قلها أنت بالإحساس نفسه، وقيّم نفسك بصدق.')),
      const SizedBox(height: 10),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: En(emotionLines[line], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
            IconButton(
              onPressed: () => setState(() {
                line = (line + 1) % emotionLines.length;
                stars = null;
                acc = null;
                round++;
              }),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final (k, x) in emotions.indexed)
              ChoiceChip(
                label: Tx('${x.$2} ${x.$1}'),
                selected: emo == k,
                onSelected: (_) => setState(() {
                  emo = k;
                  stars = null;
                  acc = null;
                  round++;
                }),
              ),
          ]),
          const SizedBox(height: 8),
          Panel(color: MC.goldPale, padding: const EdgeInsets.all(10), child: Tx('💡 ${e.$6}')),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => Voice.I.sayWith(emotionLines[line], tone: e.$4, rate: e.$5),
            icon: const Icon(Icons.volume_up_rounded),
            label: Tx('اسمع سُهيل (${e.$3})'),
          ),
          const SizedBox(height: 8),
          SpeechCapture(
            key: ValueKey(round),
            seconds: 8,
            startLabel: 'قلها أنت',
            onDone: (x, _) => setState(() => acc = compareText(emotionLines[line], x).score),
          ),
          if (acc != null) ...[
            const SizedBox(height: 8),
            Tx('وضوح الكلمات: ${(acc! * 100).round()}%', style: TextStyle(fontWeight: FontWeight.w800, color: acc! >= 0.7 ? MC.teal : MC.coral)),
            const SizedBox(height: 4),
            const Tx('هل وصل الإحساس؟ قيّم نفسك:'),
            Row(children: [
              for (var k = 1; k <= 3; k++)
                IconButton(
                  onPressed: () {
                    setState(() => stars = k);
                    AppScope.read(context).addXp(k);
                  },
                  icon: Icon(stars != null && k <= stars! ? Icons.star_rounded : Icons.star_border_rounded, color: MC.goldDeep, size: 32),
                ),
            ]),
          ],
        ]),
      ),
    ]);
  }
}
