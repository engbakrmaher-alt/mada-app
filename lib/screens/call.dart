import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ai.dart';
import '../characters.dart';
import '../prompts.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';
import 'speak.dart' show TalkReport;

// =====================================================================
// 📞 مكالمة مع سُهيل: تتكلّم فيردّ بصوته فورًا، ثم يستمع إليك من جديد،
// كأنها مكالمة حقيقية. تعمل لأي موقف (المطار، المطعم، مقابلة العمل…)،
// وفي النهاية تقييم لأدائك. على ويندوز (بلا مايك) تكتب ويردّ بصوته.
// =====================================================================

enum _St { speaking, listening, thinking, paused }

class CallScreen extends StatefulWidget {
  final Scenario scenario;
  const CallScreen({super.key, required this.scenario});
  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> with SingleTickerProviderStateMixin {
  late final AnimationController pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
  final talk = <(String, String)>[];
  final input = TextEditingController();
  _St st = _St.speaking;
  String live = '', lastAi = '', fix = '', fixNote = '', err = '';
  bool captions = true, ended = false, evaluating = false;
  Map? report;
  int secs = 0;
  Timer? clock;
  bool get mic => Voice.I.micSupported;

  @override
  void initState() {
    super.initState();
    clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !ended) setState(() => secs++);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _aiSays(widget.scenario.opening));
  }

  @override
  void dispose() {
    ended = true;
    clock?.cancel();
    pulse.dispose();
    input.dispose();
    Voice.I.stopListening();
    Voice.I.stopSpeaking();
    super.dispose();
  }

  Future<void> _aiSays(String text) async {
    if (!mounted || ended) return;
    talk.add(('ai', text));
    setState(() {
      lastAi = text;
      st = _St.speaking;
    });
    await Voice.I.say(text);
    if (!mounted || ended) return;
    if (st == _St.speaking) _listen();
  }

  Future<void> _listen() async {
    if (!mounted || ended) return;
    if (!mic) {
      setState(() => st = _St.listening);
      return;
    }
    setState(() {
      st = _St.listening;
      live = '';
    });
    var said = '';
    final ok = await Voice.I.listen(
      listenFor: const Duration(seconds: 40),
      pauseFor: const Duration(seconds: 3),
      onText: (t, fin) {
        if (!mounted) return;
        said = t;
        setState(() => live = t);
        if (fin) _userSaid(t);
      },
      onStop: () {
        if (mounted && st == _St.listening && said.trim().isNotEmpty) _userSaid(said);
      },
    );
    if (!ok && mounted) setState(() => err = 'تعذّر تشغيل الميكروفون. اكتب ردّك بالأسفل.');
  }

  Future<void> _userSaid(String text) async {
    final t = text.trim();
    if (t.isEmpty || st == _St.thinking || ended) return;
    await Voice.I.stopListening();
    final s = AppScope.read(context);
    talk.add(('me', t));
    setState(() {
      st = _St.thinking;
      live = t;
      fix = '';
      err = '';
    });
    try {
      final r = await AiService(s.settings).askJson(Prompts.chatTurn(s.profile ?? Profile(), widget.scenario, talk), quick: true);
      if (!mounted || ended) return;
      if (r is Map) {
        final f = r['fix'];
        if (f is Map && '${f['better'] ?? ''}'.trim().isNotEmpty) {
          fix = '${f['better']}';
          fixNote = '${f['note_ar'] ?? ''}';
          s.addMistake('speak', t, fix, fixNote);
        }
        final reply = '${r['reply'] ?? ''}'.trim();
        if (reply.isNotEmpty) {
          await _aiSays(reply);
          return;
        }
      }
      _listen();
    } catch (e) {
      if (mounted) {
        setState(() {
          err = errText(e);
          st = _St.paused;
        });
      }
    }
  }

  void _togglePause() {
    if (st == _St.paused) {
      setState(() => err = '');
      _listen();
    } else {
      Voice.I.stopListening();
      Voice.I.stopSpeaking();
      setState(() => st = _St.paused);
    }
  }

  Future<void> _hangUp() async {
    ended = true;
    clock?.cancel();
    await Voice.I.stopListening();
    await Voice.I.stopSpeaking();
    final s = AppScope.read(context);
    final mine = talk.where((m) => m.$1 == 'me').length;
    if (mine >= 2) {
      if (!s.done('call')) s.award(25, 'call');
    }
    setState(() => evaluating = mine >= 2);
    if (mine < 2) return;
    try {
      final r = await AiService(s.settings).askJson(Prompts.talkReport(s.profile ?? Profile(), widget.scenario, talk));
      if (r is Map) {
        report = r;
        s.addHistory('speak', '${r['level'] ?? ''}');
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => evaluating = false);
    }
  }

  String get _clock => '${(secs ~/ 60).toString().padLeft(2, '0')}:${(secs % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    if (ended) {
      return PageBody(children: [
        Panel(
          child: Column(children: [
            const Sohail(size: 80, talking: false),
            const SizedBox(height: 8),
            Tx('انتهت المكالمة · $_clock', style: display(20)),
            if (talk.where((m) => m.$1 == 'me').length < 2)
              const Padding(padding: EdgeInsets.only(top: 6), child: Muted('تحدّث مرتين على الأقل في المرة القادمة لأقيّم أداءك.')),
          ]),
        ),
        const SizedBox(height: 12),
        if (evaluating) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
        if (err.isNotEmpty) ErrorText(err),
        if (report != null) TalkReport(report!),
        const SizedBox(height: 12),
        GradientButton(
          label: 'مكالمة جديدة',
          icon: Icons.call_rounded,
          onPressed: () => Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: Tx(widget.scenario.ar)), body: CallScreen(scenario: widget.scenario))),
          ),
        ),
      ]);
    }

    final label = switch (st) {
      _St.speaking => 'سُهيل يتحدّث…',
      _St.listening => mic ? 'أستمع إليك… تكلّم بالإنجليزية' : 'اكتب ردّك بالأسفل',
      _St.thinking => 'يفكّر…',
      _St.paused => 'متوقفة مؤقتًا',
    };
    final ringColor = st == _St.listening ? MC.coral : MC.violet;

    return Container(
      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFE3F1), Color(0xFFE6DDFF)])),
      child: SafeArea(
        child: Column(children: [
          const SizedBox(height: 12),
          Tx(widget.scenario.ar, style: display(20)),
          Text(_clock, style: enText(15, color: MC.muted)),
          Expanded(
            child: Center(
              child: AnimatedBuilder(
                animation: pulse,
                builder: (_, __) => CustomPaint(
                  painter: _Rings(pulse.value, ringColor, st == _St.speaking || st == _St.listening),
                  child: const SizedBox(width: 260, height: 260, child: Center(child: Sohail(size: 130, talking: true))),
                ),
              ),
            ),
          ),
          Tx(label, style: TextStyle(color: ringColor, fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 8),
          if (captions)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Column(children: [
                  if (lastAi.isNotEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(18)),
                      child: En(lastAi, style: const TextStyle(fontSize: 16)),
                    ),
                  if (live.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(color: MC.coral.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(16)),
                        child: En(live, style: const TextStyle(fontSize: 15)),
                      ),
                    ),
                  ],
                  if (fix.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: MC.teal.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          const Icon(Icons.auto_fix_high_rounded, size: 16, color: MC.teal),
                          const SizedBox(width: 6),
                          Expanded(child: En(fix, style: const TextStyle(fontWeight: FontWeight.w700))),
                        ]),
                        if (fixNote.isNotEmpty) Text(fixNote, style: const TextStyle(color: MC.muted, fontSize: 13)),
                      ]),
                    ),
                  ],
                ]),
              ),
            ),
          if (err.isNotEmpty) Padding(padding: const EdgeInsets.all(8), child: ErrorText(err)),
          if (!mic && st == _St.listening)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: TextField(
                  controller: input,
                  autofocus: true,
                  textDirection: TextDirection.ltr,
                  onSubmitted: (v) {
                    input.clear();
                    _userSaid(v);
                  },
                  decoration: InputDecoration(
                    hintText: 'Type your reply…',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(99), borderSide: BorderSide.none),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.send_rounded, color: MC.coral),
                      onPressed: () {
                        final v = input.text;
                        input.clear();
                        _userSaid(v);
                      },
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _roundBtn(captions ? Icons.closed_caption_rounded : Icons.closed_caption_disabled_rounded, Colors.white, MC.ink,
                tr(captions ? 'إخفاء النص' : 'إظهار النص'), () => setState(() => captions = !captions)),
            const SizedBox(width: 22),
            _roundBtn(Icons.call_end_rounded, const Color(0xFFE5484D), Colors.white, tr('إنهاء المكالمة'), _hangUp, big: true),
            const SizedBox(width: 22),
            _roundBtn(st == _St.paused ? Icons.play_arrow_rounded : Icons.pause_rounded, Colors.white, MC.ink,
                tr(st == _St.paused ? 'متابعة' : 'إيقاف مؤقت'), _togglePause),
          ]),
          const SizedBox(height: 24),
        ]),
      ),
    );
  }

  Widget _roundBtn(IconData icon, Color bg, Color fg, String tip, VoidCallback onTap, {bool big = false}) => Tooltip(
        message: tip,
        child: Material(
          color: bg,
          shape: const CircleBorder(),
          elevation: 3,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: big ? 76 : 58, height: big ? 76 : 58, child: Icon(icon, color: fg, size: big ? 34 : 26)),
          ),
        ),
      );
}

/// حلقات نابضة حول سُهيل
class _Rings extends CustomPainter {
  final double t;
  final Color c;
  final bool active;
  _Rings(this.t, this.c, this.active);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final base = size.shortestSide / 2 * 0.62;
    canvas.drawCircle(center, base, Paint()..color = Colors.white.withValues(alpha: 0.75));
    if (!active) return;
    for (var i = 0; i < 3; i++) {
      final k = (t + i / 3) % 1;
      final r = base + k * size.shortestSide * 0.22;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6 * (1 - k)
          ..color = c.withValues(alpha: 0.45 * (1 - k)),
      );
    }
    final p = Paint()..color = c.withValues(alpha: 0.18);
    canvas.drawCircle(center, base * (1 + 0.04 * math.sin(t * math.pi * 2)), p);
  }

  @override
  bool shouldRepaint(_Rings o) => o.t != t || o.c != c || o.active != active;
}

// =====================================================================
// ✈️ مواقف من الحياة: معرض بطاقات، كل بطاقة مكالمة بدور مختلف
// =====================================================================
const _lifeIds = ['debate', 'journalist', 'group', 'airport', 'restaurant', 'interview', 'doctor', 'travel', 'shopping', 'bank', 'pharmacy', 'taxi', 'small', 'meeting', 'call', 'service', 'free'];
const _lifeIcons = {
  'debate': ('⚖️', Color(0xFFE5484D)),
  'journalist': ('🎤', Color(0xFF6A5ACD)),
  'group': ('👥', Color(0xFF22B07D)),
  'airport': ('✈️', Color(0xFF4FA3FF)),
  'restaurant': ('🍽️', Color(0xFFFF8A3D)),
  'interview': ('💼', Color(0xFF8F6BFF)),
  'doctor': ('🩺', Color(0xFF2EC4A6)),
  'travel': ('🏨', Color(0xFFFF5FA8)),
  'shopping': ('🛍️', Color(0xFFE0569B)),
  'bank': ('🏦', Color(0xFF3D7BFF)),
  'pharmacy': ('💊', Color(0xFF22B07D)),
  'taxi': ('🚕', Color(0xFFF2B01E)),
  'small': ('☕', Color(0xFFB07A4F)),
  'meeting': ('📊', Color(0xFF6A5ACD)),
  'call': ('☎️', Color(0xFF00A3C4)),
  'service': ('🎧', Color(0xFFE5484D)),
  'free': ('🌟', Color(0xFFFF5FA8)),
};

class LifeScenariosScreen extends StatelessWidget {
  const LifeScenariosScreen({super.key});

  void _open(BuildContext context, Scenario sc) => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => Scaffold(appBar: AppBar(title: Tx(sc.ar)), body: CallScreen(scenario: sc)),
      ));

  @override
  Widget build(BuildContext context) {
    final list = [for (final id in _lifeIds) ...scenarios.where((s) => s.id == id)];
    return PageBody(children: [
      Panel(
        gradient: const LinearGradient(colors: [Color(0xFFFFD6E8), Color(0xFFE6DDFF)]),
        child: Row(children: [
          const Sohail(size: 64, talking: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Tx('مكالمة مع سُهيل', style: display(20)),
              const Tx('اختر موقفًا، وسيمثّل سُهيل الطرف الآخر بصوته. في النهاية تقييم لأدائك وعبارات مفيدة.', style: TextStyle(height: 1.5)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      LayoutBuilder(builder: (context, c) {
        final cols = c.maxWidth >= 900 ? 5 : c.maxWidth >= 600 ? 4 : 2;
        return GridView.count(
          crossAxisCount: cols,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.05,
          children: [
            for (final sc in list)
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
                child: InkWell(
                  borderRadius: BorderRadius.circular(26),
                  onTap: () => _open(context, sc),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Container(
                        width: 64,
                        height: 64,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: (_lifeIcons[sc.id]?.$2 ?? MC.coral).withValues(alpha: 0.15)),
                        child: Text(_lifeIcons[sc.id]?.$1 ?? '💬', style: const TextStyle(fontSize: 32)),
                      ),
                      const SizedBox(height: 10),
                      Tx(sc.ar, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      const SizedBox(height: 4),
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.call_rounded, size: 14, color: _lifeIcons[sc.id]?.$2 ?? MC.coral),
                        const SizedBox(width: 4),
                        Tx('اتصل', style: TextStyle(color: _lifeIcons[sc.id]?.$2 ?? MC.coral, fontWeight: FontWeight.w700, fontSize: 13)),
                      ]),
                    ]),
                  ),
                ),
              ),
          ],
        );
      }),
    ]);
  }
}
