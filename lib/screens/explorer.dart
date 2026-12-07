import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ai.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';
import '../world_data.dart';

// =====================================================================
// 🔭 المستكشف: طبقات النماذج، شريط الزمن، دليل التجميع، الخريطة والاتجاهات، الإيماءات
// =====================================================================

final _rng = math.Random();

class ExplorerHub extends StatelessWidget {
  const ExplorerHub({super.key});

  @override
  Widget build(BuildContext context) {
    final tools = [
      ('🧅', 'الطبقات الخفية', 'فكّك جسم الإنسان أو السيارة أو البركان طبقة طبقة، وتعلّم اسم كل جزء ووظيفته.', const LayersScreen()),
      ('⏳', 'شريط الزمن', 'شاهد كيف يتغيّر الشيء عبر الزمن: من البذرة إلى الشجرة، ومن الهاتف القديم إلى الذكي.', const TimelineScreen()),
      ('🧩', 'دليل التجميع', 'رتّب خطوات تجميع رفّ أو دراجة حسب التعليمات الإنجليزية.', const AssemblyScreen()),
      ('🗺️', 'الخريطة والاتجاهات', 'اتبع الاتجاهات المسموعة على خريطة المدينة: Go straight, turn left…', const DirectionsScreen()),
      ('👍', 'لغة الإيماءات', 'ماذا تعني كل إيماءة بالإنجليزية؟ تعلّم وخمّن.', const GesturesScreen()),
    ];
    return PageBody(children: [
      for (final t in tools)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              leading: Text(t.$1, style: const TextStyle(fontSize: 34)),
              title: Tx(t.$2, style: const TextStyle(fontWeight: FontWeight.w900)),
              subtitle: Tx(t.$3),
              onTap: () => openPage(context, t.$2, t.$4),
            ),
          ),
        ),
    ]);
  }
}

/// اختيار موضوع (من القائمة أو كتابة موضوع خاص)
Widget _subjects(List<(String, String, String)> list, String sel, void Function(String en) pick) => Wrap(spacing: 6, runSpacing: 6, children: [
      for (final s in list) ChoiceChip(label: Tx('${s.$1} ${s.$3}'), selected: sel == s.$2, onSelected: (_) => pick(s.$2)),
    ]);

// ------------------------------------------------------------------ الطبقات الخفية
class LayersScreen extends StatefulWidget {
  const LayersScreen({super.key});
  @override
  State<LayersScreen> createState() => _LayersScreenState();
}

class _LayersScreenState extends State<LayersScreen> {
  String subject = layerSubjects.first.$2;
  final custom = TextEditingController();
  List<Map> layers = [];
  final off = <int>{};
  int sel = 0;
  double explode = 0.6;
  bool busy = false;
  String err = '';

  Future<void> _load() async {
    final s = AppScope.read(context);
    final subj = custom.text.trim().isNotEmpty ? custom.text.trim() : subject;
    setState(() {
      busy = true;
      err = '';
      layers = [];
      off.clear();
      sel = 0;
    });
    try {
      final r = await AiService(s.settings).askJson('''Explain "$subj" as an exploded model with 3 to 5 layers from outside to inside, for an English learner at CEFR ${(s.profile?.level ?? 'b1').toUpperCase()}.
Educational and accurate; no medical or safety advice. Return ONLY JSON:
{"layers":[{"emoji":"one emoji","name_en":"layer name","name_ar":"Arabic","parts":[{"en":"part","ar":"Arabic","function_en":"one simple sentence about what it does"}]}]}''');
      if (r is Map) {
        layers = (r['layers'] as List? ?? const []).whereType<Map>().toList();
        s.addXp(3);
        s.track('explorer');
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    custom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cur = layers.isEmpty ? null : layers[sel.clamp(0, layers.length - 1)];
    return PageBody(children: [
      _subjects(layerSubjects, subject, (v) => setState(() {
            subject = v;
            custom.clear();
          })),
      const SizedBox(height: 8),
      TextField(controller: custom, textDirection: TextDirection.ltr, decoration: InputDecoration(labelText: tr('أو اكتب موضوعًا آخر بالإنجليزية'), border: const OutlineInputBorder())),
      const SizedBox(height: 8),
      GradientButton(label: busy ? 'يفكّك…' : 'فكّك النموذج', icon: Icons.layers_rounded, onPressed: busy ? null : _load),
      ErrorText(err),
      if (busy) const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator())),
      if (layers.isNotEmpty) ...[
        const SizedBox(height: 10),
        Row(children: [const Tx('التفكيك:'), Expanded(child: Slider(value: explode, onChanged: (v) => setState(() => explode = v)))]),
        SizedBox(
          height: 120 + layers.length * 70 * explode + 40,
          child: Stack(alignment: Alignment.topCenter, children: [
            for (var i = layers.length - 1; i >= 0; i--)
              if (!off.contains(i))
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutBack,
                  top: i * 70 * explode + 10,
                  left: 20.0 + i * 6,
                  right: 20.0 + i * 6,
                  child: GestureDetector(
                    onTap: () {
                      setState(() => sel = i);
                      Voice.I.say('${layers[i]['name_en']}');
                    },
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.002)
                        ..rotateX(0.85),
                      child: Container(
                        height: 110,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          gradient: LinearGradient(colors: [
                            HSLColor.fromAHSL(1, (200 + i * 45) % 360, 0.7, 0.72).toColor(),
                            HSLColor.fromAHSL(1, (240 + i * 45) % 360, 0.7, 0.62).toColor(),
                          ]),
                          border: Border.all(color: sel == i ? Colors.white : Colors.transparent, width: 4),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 14, offset: const Offset(0, 10))],
                        ),
                        alignment: Alignment.center,
                        child: Text('${layers[i]['emoji'] ?? '◼️'}  ${layers[i]['name_en']}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 22)),
                      ),
                    ),
                  ),
                ),
          ]),
        ),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final (i, l) in layers.indexed)
            FilterChip(
              label: Text('${l['name_ar'] ?? l['name_en']}'),
              selected: !off.contains(i),
              onSelected: (v) => setState(() => v ? off.remove(i) : off.add(i)),
            ),
        ]),
        const Muted('أخفِ الطبقات الخارجية لترى ما تحتها، والمس طبقة لعرض أجزائها.'),
        if (cur != null) ...[
          const SizedBox(height: 8),
          Tx('${cur['emoji'] ?? ''} ${cur['name_ar'] ?? ''} — ${cur['name_en']}', style: display(17)),
          for (final p in (cur['parts'] as List? ?? const []).whereType<Map>())
            Card(
              child: ListTile(
                title: En('${p['en']} — ${p['ar'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: En('${p['function_en'] ?? ''}'),
                trailing: SpeakButton('${p['en']}. ${p['function_en'] ?? ''}'),
              ),
            ),
        ],
      ],
    ]);
  }
}

// ------------------------------------------------------------------ شريط الزمن
class TimelineScreen extends StatefulWidget {
  const TimelineScreen({super.key});
  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  String subject = timeSubjects.first.$2;
  List<Map> stages = [];
  double pos = 0;
  bool busy = false, playing = false;
  String err = '';

  Future<void> _load() async {
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
      stages = [];
      pos = 0;
    });
    try {
      final r = await AiService(s.settings).askJson('''Show "$subject" as a timeline of 5 to 7 stages for an English learner at CEFR ${(s.profile?.level ?? 'b1').toUpperCase()}.
Use time expressions (first, after two weeks, by 1900, eventually) and the right tenses. Return ONLY JSON:
{"stages":[{"emoji":"one emoji","label":"short time label e.g. Day 1 / 1876","en":"one or two sentences","ar":"Modern Standard Arabic"}]}''');
      if (r is Map) {
        stages = (r['stages'] as List? ?? const []).whereType<Map>().toList();
        s.addXp(3);
        s.track('explorer');
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _play() async {
    setState(() => playing = true);
    for (var i = pos.round(); i < stages.length && playing && mounted; i++) {
      setState(() => pos = i.toDouble());
      await Voice.I.say('${stages[i]['label']}. ${stages[i]['en']}');
      await Future.delayed(const Duration(milliseconds: 500));
    }
    if (mounted) setState(() => playing = false);
  }

  @override
  void dispose() {
    playing = false;
    Voice.I.stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final i = pos.round().clamp(0, stages.isEmpty ? 0 : stages.length - 1);
    return PageBody(children: [
      _subjects(timeSubjects, subject, (v) => setState(() => subject = v)),
      const SizedBox(height: 8),
      GradientButton(label: busy ? 'لحظة…' : 'اعرض الزمن', icon: Icons.timeline_rounded, onPressed: busy ? null : _load),
      ErrorText(err),
      if (busy) const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator())),
      if (stages.isNotEmpty) ...[
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          transitionBuilder: (c, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
          child: Panel(
            key: ValueKey(i),
            gradient: LinearGradient(colors: [
              HSLColor.fromAHSL(1, (i * 50 + 180) % 360, 0.75, 0.88).toColor(),
              HSLColor.fromAHSL(1, (i * 50 + 230) % 360, 0.75, 0.82).toColor(),
            ]),
            child: Column(children: [
              Text('${stages[i]['emoji'] ?? '⏳'}', style: const TextStyle(fontSize: 80)),
              En('${stages[i]['label']}', style: display(22)),
              const SizedBox(height: 6),
              En('${stages[i]['en']}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, height: 1.5)),
              Text('${stages[i]['ar'] ?? ''}', textAlign: TextAlign.center, style: const TextStyle(color: MC.muted)),
            ]),
          ),
        ),
        Slider(value: pos, min: 0, max: (stages.length - 1).toDouble(), divisions: math.max(1, stages.length - 1), onChanged: (v) => setState(() => pos = v)),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (final (k, s) in stages.indexed) Padding(padding: const EdgeInsets.all(3), child: Text('${s['emoji'] ?? '•'}', style: TextStyle(fontSize: k == i ? 26 : 16))),
        ]),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: playing ? () => setState(() => playing = false) : _play,
          icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
          label: Tx(playing ? 'أوقف' : 'شغّل الرحلة'),
        ),
      ],
    ]);
  }
}

// ------------------------------------------------------------------ دليل التجميع
class AssemblyScreen extends StatefulWidget {
  const AssemblyScreen({super.key});
  @override
  State<AssemblyScreen> createState() => _AssemblyScreenState();
}

class _AssemblyScreenState extends State<AssemblyScreen> {
  String subject = assemblySubjects.first.$2;
  List<Map> correct = [], shown = [];
  bool busy = false, checked = false;
  String err = '';

  Future<void> _load() async {
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
      correct = [];
      shown = [];
      checked = false;
    });
    try {
      final r = await AiService(s.settings).askJson('''Write step-by-step instructions to assemble/make $subject, for an English learner at CEFR ${(s.profile?.level ?? 'b1').toUpperCase()}.
6 to 8 short imperative steps in the correct order, each with a clear sequencing clue (first, next, after that, finally) only where natural. Safe, no power tools. Return ONLY JSON:
{"steps":[{"en":"imperative step","ar":"Arabic"}]}''');
      if (r is Map) {
        correct = (r['steps'] as List? ?? const []).whereType<Map>().toList();
        shown = [...correct]..shuffle(_rng);
        s.track('explorer');
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  int get right => [for (var i = 0; i < shown.length; i++) shown[i] == correct[i]].where((x) => x).length;

  @override
  Widget build(BuildContext context) => PageBody(children: [
        _subjects(assemblySubjects, subject, (v) => setState(() => subject = v)),
        const SizedBox(height: 8),
        GradientButton(label: busy ? 'لحظة…' : 'أعطني التعليمات مبعثرة', icon: Icons.extension_rounded, onPressed: busy ? null : _load),
        ErrorText(err),
        if (busy) const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator())),
        if (shown.isNotEmpty) ...[
          const SizedBox(height: 8),
          const Muted('اسحب الخطوات (من المقبض) لترتيبها من الأولى إلى الأخيرة، ثم اضغط «تحقّق».'),
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            onReorder: (a, b) => setState(() {
              if (b > a) b--;
              shown.insert(b, shown.removeAt(a));
              checked = false;
            }),
            children: [
              for (final (i, st) in shown.indexed)
                Card(
                  key: ValueKey(st),
                  color: !checked ? null : (st == correct[i] ? MC.tealSoft : MC.coralSoft),
                  child: ListTile(
                    leading: CircleAvatar(child: Text('${i + 1}')),
                    title: En('${st['en']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: checked ? Text('${st['ar'] ?? ''}') : null,
                    trailing: SpeakButton('${st['en']}'),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () {
              setState(() => checked = true);
              if (right == shown.length) {
                AppScope.read(context).addXp(5);
                snack(context, 'تجميع مثالي! 🎉');
              }
            },
            child: Tx(checked ? 'صحيح: $right / ${shown.length}' : 'تحقّق'),
          ),
        ],
      ]);
}

// ------------------------------------------------------------------ الخريطة والاتجاهات
const _places = [
  ('🏦', 'the bank'), ('🏥', 'the hospital'), ('☕', 'the café'), ('🏫', 'the school'), ('🏪', 'the supermarket'), ('🏨', 'the hotel'),
  ('⛪', 'the church'), ('🕌', 'the mosque'), ('🏛️', 'the museum'), ('📮', 'the post office'), ('🚉', 'the station'), ('🏟️', 'the stadium'),
  ('🌳', 'the park'), ('💊', 'the pharmacy'), ('🍕', 'the pizza place'), ('📚', 'the library'),
];

/// يولّد مسارًا: يبدأ من (2,4) متجهًا للأعلى، ويرجع (الوجهة، التعليمات)
((int, int), List<String>) makeRoute(math.Random r, {int size = 5, int turns = 2}) {
  for (var attempt = 0; attempt < 200; attempt++) {
    var x = size ~/ 2, y = size - 1, dir = 0; // 0 شمال، 1 شرق، 2 جنوب، 3 غرب
    final steps = <String>[];
    var ok = true;
    for (var k = 0; k <= turns; k++) {
      if (k > 0) {
        final right = r.nextBool();
        dir = (dir + (right ? 1 : 3)) % 4;
        steps.add(right ? 'Turn right.' : 'Turn left.');
      }
      final n = 1 + r.nextInt(2);
      final nx = x + const [0, 1, 0, -1][dir] * n, ny = y + const [-1, 0, 1, 0][dir] * n;
      if (nx < 0 || ny < 0 || nx >= size || ny >= size) {
        ok = false;
        break;
      }
      x = nx;
      y = ny;
      steps.add(n == 1 ? 'Go straight for one block.' : 'Go straight for $n blocks.');
    }
    if (ok && !(x == size ~/ 2 && y == size - 1)) return ((x, y), steps);
  }
  return ((size ~/ 2, 0), ['Go straight for four blocks.']);
}

class DirectionsScreen extends StatefulWidget {
  const DirectionsScreen({super.key});
  @override
  State<DirectionsScreen> createState() => _DirectionsScreenState();
}

class _DirectionsScreenState extends State<DirectionsScreen> {
  static const size = 5;
  final grid = <(int, int), int>{}; // الخلية → رقم المكان
  (int, int) target = (0, 0);
  List<String> steps = [];
  int turns = 1, score = 0, total = 0;
  (int, int)? tapped;

  @override
  void initState() {
    super.initState();
    _new();
  }

  void _new() {
    final r = makeRoute(_rng, size: size, turns: turns);
    final places = List.generate(_places.length, (i) => i)..shuffle(_rng);
    grid.clear();
    var k = 0;
    // الوجهة + أماكن أخرى مشتّتة
    grid[r.$1] = places[k++];
    for (var j = 0; j < 8; j++) {
      final c = (_rng.nextInt(size), _rng.nextInt(size));
      if (!grid.containsKey(c) && c != (size ~/ 2, size - 1)) grid[c] = places[k++ % places.length];
    }
    setState(() {
      target = r.$1;
      steps = r.$2;
      tapped = null;
    });
    _speak();
  }

  void _speak() => Voice.I.say('You are at the start, facing north. ${steps.join(' ')} Where are you?');

  void _tap((int, int) c) {
    if (tapped != null || !grid.containsKey(c)) return;
    final ok = c == target;
    setState(() {
      tapped = c;
      total++;
      if (ok) score++;
    });
    if (ok) {
      AppScope.read(context).addXp(2);
      if (score % 3 == 0 && turns < 3) turns++;
    }
    Voice.I.say(ok ? 'Yes! You are at ${_places[grid[target]!].$2}.' : 'No, you are at ${_places[grid[target]!].$2}.');
  }

  @override
  void dispose() {
    Voice.I.stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Tx('🧍 البداية أسفل الخريطة، ووجهك إلى الأعلى (north).', style: display(14)),
              const Spacer(),
              Text('$score / $total', style: display(16, color: MC.teal)),
            ]),
            const SizedBox(height: 6),
            for (final st in steps) En('• $st', style: const TextStyle(fontWeight: FontWeight.w700)),
            Row(children: [
              TextButton.icon(onPressed: _speak, icon: const Icon(Icons.volume_up_rounded), label: const Tx('اسمع الاتجاهات')),
              const Spacer(),
              TextButton(onPressed: _new, child: const Tx('مهمة جديدة')),
            ]),
          ]),
        ),
        const SizedBox(height: 10),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Transform(
              alignment: Alignment.bottomCenter,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateX(0.5),
              child: AspectRatio(
                aspectRatio: 1,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: const Color(0xFF7D8597), borderRadius: BorderRadius.circular(20)),
                  child: GridView.count(
                    crossAxisCount: size,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    children: [
                      for (var y = 0; y < size; y++)
                        for (var x = 0; x < size; x++) _cell((x, y)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (tapped != null)
          Tx(tapped == target ? 'وصلت! ✓ (${_places[grid[target]!].$2})' : 'الوجهة الصحيحة: ${_places[grid[target]!].$2}',
              textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w900, color: tapped == target ? MC.teal : MC.coral)),
        const Muted('كل ثلاث إجابات صحيحة تزيد عدد المنعطفات.'),
      ]);

  Widget _cell((int, int) c) {
    final start = c == (size ~/ 2, size - 1);
    final p = grid[c];
    final reveal = tapped != null && c == target;
    return GestureDetector(
      onTap: () => _tap(c),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: reveal ? MC.goldPale : (p != null ? const Color(0xFFEFF6EE) : const Color(0xFFB9D7A8)),
          borderRadius: BorderRadius.circular(10),
          border: tapped == c ? Border.all(color: c == target ? MC.teal : MC.coral, width: 3) : null,
        ),
        alignment: Alignment.center,
        child: Text(start ? '🧍' : (p != null ? _places[p].$1 : '🌿'), style: TextStyle(fontSize: p != null || start ? 26 : 14)),
      ),
    );
  }
}

// ------------------------------------------------------------------ الإيماءات
class GesturesScreen extends StatefulWidget {
  const GesturesScreen({super.key});
  @override
  State<GesturesScreen> createState() => _GesturesScreenState();
}

class _GesturesScreenState extends State<GesturesScreen> {
  bool quiz = false;
  int q = 0, right = 0, total = 0;
  int? pick;
  List<int> opts = [];

  void _next() {
    q = _rng.nextInt(gestures.length);
    final o = {q};
    while (o.length < 4) {
      o.add(_rng.nextInt(gestures.length));
    }
    setState(() {
      opts = o.toList()..shuffle(_rng);
      pick = null;
    });
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        Wrap(spacing: 6, children: [
          ChoiceChip(label: const Tx('تعلّم'), selected: !quiz, onSelected: (_) => setState(() => quiz = false)),
          ChoiceChip(
            label: const Tx('خمّن'),
            selected: quiz,
            onSelected: (_) {
              quiz = true;
              _next();
            },
          ),
        ]),
        const SizedBox(height: 10),
        if (!quiz)
          for (final g in gestures)
            Card(
              child: ListTile(
                leading: Text(g.$1, style: const TextStyle(fontSize: 32)),
                title: En(g.$3, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('${g.$2} · ${g.$4}'),
                trailing: SpeakButton(g.$3),
              ),
            )
        else ...[
          Center(child: Text(gestures[q].$1, style: const TextStyle(fontSize: 96))),
          Center(child: Tx('ماذا تعني هذه الإيماءة؟  ($right / $total)', style: display(16))),
          const SizedBox(height: 8),
          for (final o in opts)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  backgroundColor: pick == null ? null : (o == q ? MC.teal.withValues(alpha: 0.15) : (pick == o ? MC.coral.withValues(alpha: 0.12) : null)),
                ),
                onPressed: pick != null
                    ? null
                    : () {
                        setState(() {
                          pick = o;
                          total++;
                          if (o == q) right++;
                        });
                        Voice.I.say(gestures[q].$3);
                        if (o == q) AppScope.read(context).addXp(1);
                      },
                child: En(gestures[o].$3),
              ),
            ),
          if (pick != null) TextButton(onPressed: _next, child: const Tx('التالية')),
        ],
      ]);
}
