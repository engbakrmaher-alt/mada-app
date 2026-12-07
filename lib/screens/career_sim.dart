import 'package:flutter/material.dart';

import '../ai.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';
import '../world_data.dart';

// =====================================================================
// 💼 محاكاة المهن: قرارات بالإنجليزية تغيّر مؤشرات حيّة، ولكل قرار نتيجة
// =====================================================================

/// تطبيق أثر قرار على المؤشرات (بين 0 و100)
Map<String, int> applyEffects(Map<String, int> kpi, Map effects) => {
      for (final e in kpi.entries) e.key: (e.value + ((effects[e.key] as num?)?.round() ?? 0)).clamp(0, 100),
    };

class CareerHub extends StatelessWidget {
  const CareerHub({super.key});

  @override
  Widget build(BuildContext context) => PageBody(children: [
        const Panel(
          gradient: LinearGradient(colors: [Color(0xFF3D7BFF), Color(0xFF0FA39A)]),
          child: Tx('💼 عِش يومًا في وظيفة: مواقف حقيقية، وقرارات بالإنجليزية، ومؤشرات تتحرّك حسب قراراتك، وتقرير في النهاية. كل البيانات خيالية للتعلّم.',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, height: 1.6)),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(builder: (context, c) {
          final cols = c.maxWidth >= 900 ? 4 : c.maxWidth >= 560 ? 3 : 2;
          return GridView.count(
            crossAxisCount: cols,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.05,
            children: [
              for (final s in careerSims)
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => openPage(context, s.title, CareerSimScreen(sim: s)),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Container(
                          width: 58,
                          height: 58,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(shape: BoxShape.circle, color: s.color.withValues(alpha: 0.15)),
                          child: Text(s.emoji, style: const TextStyle(fontSize: 30)),
                        ),
                        const SizedBox(height: 8),
                        Tx(s.title, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontWeight: FontWeight.w800)),
                      ]),
                    ),
                  ),
                ),
            ],
          );
        }),
      ]);
}

class CareerSimScreen extends StatefulWidget {
  final CareerSim sim;
  const CareerSimScreen({super.key, required this.sim});
  @override
  State<CareerSimScreen> createState() => _CareerSimScreenState();
}

class _CareerSimScreenState extends State<CareerSimScreen> {
  static const rounds = 6;
  late Map<String, int> kpi = {for (final k in widget.sim.kpis) k.$1: 50};
  final log = <String>[];
  Map? turn, report;
  int round = 0;
  int? pick;
  bool busy = false, showAr = false;
  String err = '';
  final own = TextEditingController();
  String? ownResult;

  CareerSim get sim => widget.sim;

  String get _kpiText => kpi.entries.map((e) => '${e.key}=${e.value}').join(', ');

  Future<void> _next() async {
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
      pick = null;
      ownResult = null;
      own.clear();
    });
    try {
      final r = await AiService(s.settings).askJson('''Business English simulation. The learner is ${sim.roleEn}; setting: ${sim.setting}. Learner level CEFR ${(s.profile?.level ?? 'b1').toUpperCase()}.
Round ${round + 1} of $rounds. Current indicators (0–100): $_kpiText. Previous decisions: ${log.isEmpty ? 'none' : log.join(' | ')}.
Create the next realistic situation that follows from earlier decisions (fictional, safe). Give 3 options with different trade-offs; effects change indicators by -20..+20.
Return ONLY JSON: {"situation_en":"3-4 sentences, may include a short email or message","situation_ar":"Arabic summary",
"options":[{"en":"what the learner says or does","effects":{${sim.kpis.map((k) => '"${k.$1}":0').join(',')}},"consequence_en":"what happens","consequence_ar":"Arabic"}],
"words":[{"en":"business word","ar":"meaning"}]}''');
      if (r is Map) {
        turn = r;
        Voice.I.say('${r['situation_en'] ?? ''}');
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _choose(int k, Map o) {
    setState(() {
      pick = k;
      kpi = applyEffects(kpi, (o['effects'] as Map?) ?? {});
      log.add('R${round + 1}: ${o['en']}');
      round++;
    });
    AppScope.read(context).addXp(2);
    Voice.I.say('${o['consequence_en'] ?? ''}');
  }

  /// ردّ حرّ بكلماتك: يقيّمه سُهيل ويحدّد أثره
  Future<void> _ownReply() async {
    if (own.text.trim().split(' ').length < 4) return;
    final s = AppScope.read(context);
    setState(() => busy = true);
    try {
      final r = await AiService(s.settings).askJson('''Simulation: ${sim.setting}. Situation: ${turn!['situation_en']}
The learner responded in their own words: "${own.text.trim()}"
Judge the decision and the English. Return ONLY JSON: {"effects":{${sim.kpis.map((k) => '"${k.$1}":0').join(',')}},"consequence_en":"what happens","corrected":"their reply in better English","note_ar":"short Arabic feedback"}''');
      if (r is Map) {
        setState(() {
          kpi = applyEffects(kpi, (r['effects'] as Map?) ?? {});
          log.add('R${round + 1}: ${own.text.trim()}');
          round++;
          pick = -1;
          ownResult = '→ ${r['consequence_en'] ?? ''}\n✏️ ${r['corrected'] ?? ''}\n${r['note_ar'] ?? ''}';
        });
        s.addXp(4);
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _finish() async {
    final s = AppScope.read(context);
    setState(() => busy = true);
    try {
      final r = await AiService(s.settings).askJson('''End of the simulation "${sim.setting}" where the learner was ${sim.roleEn}. Final indicators: $_kpiText. Decisions: ${log.join(' | ')}.
Write a short performance report. Return ONLY JSON: {"score":0-100,"summary_ar":"3 sentences in Modern Standard Arabic","strengths":["English"],"improve":["English"],"key_phrases":["useful professional phrase"]}''');
      if (r is Map) {
        report = r;
        s.addXp(10);
        s.track('career');
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    own.dispose();
    Voice.I.stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = turn;
    return PageBody(children: [
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Text(sim.emoji, style: const TextStyle(fontSize: 34)),
            const SizedBox(width: 10),
            Expanded(child: Tx(sim.title, style: display(19))),
            Text('${round.clamp(0, rounds)} / $rounds', style: display(15, color: sim.color)),
          ]),
          if (sim.disclaimer.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Muted(sim.disclaimer)),
          const SizedBox(height: 8),
          for (final k in sim.kpis)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                SizedBox(width: 110, child: Tx(k.$2, style: const TextStyle(fontWeight: FontWeight.w700))),
                Expanded(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: kpi[k.$1]! / 100),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(value: v, minHeight: 12, backgroundColor: MC.line, color: v >= 0.6 ? MC.teal : (v >= 0.35 ? MC.goldDeep : MC.coral)),
                    ),
                  ),
                ),
                SizedBox(width: 40, child: Text('${kpi[k.$1]}', textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w900))),
              ]),
            ),
        ]),
      ),
      const SizedBox(height: 10),
      ErrorText(err),
      if (report == null && round < rounds && (t == null || pick != null))
        GradientButton(label: busy ? 'لحظة…' : (t == null ? 'ابدأ يوم العمل' : 'الموقف التالي'), icon: Icons.play_arrow_rounded, onPressed: busy ? null : _next),
      if (report == null && round >= rounds && pick != null) GradientButton(label: busy ? 'لحظة…' : 'التقرير النهائي', icon: Icons.assessment_rounded, onPressed: busy ? null : _finish),
      if (busy) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
      if (t != null && report == null) ...[
        const SizedBox(height: 10),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [Tx('الموقف', style: display(15)), const Spacer(), SpeakButton('${t['situation_en']}')]),
            En('${t['situation_en']}', style: const TextStyle(fontSize: 15.5, height: 1.6)),
            if (showAr) Text('${t['situation_ar'] ?? ''}', style: const TextStyle(color: MC.muted)) else TextButton(onPressed: () => setState(() => showAr = true), child: const Tx('ملخّص بالعربية')),
          ]),
        ),
        for (final (k, o) in (t['options'] as List? ?? const []).whereType<Map>().indexed) ...[
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              alignment: AlignmentDirectional.centerStart,
              padding: const EdgeInsets.all(12),
              backgroundColor: pick == k ? sim.color.withValues(alpha: 0.12) : null,
            ),
            onPressed: pick != null ? null : () => _choose(k, o),
            child: En('${o['en']}'),
          ),
          if (pick == k)
            Panel(
              color: MC.tealSoft,
              padding: const EdgeInsets.all(10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                En('→ ${o['consequence_en'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('${o['consequence_ar'] ?? ''}'),
              ]),
            ),
          const SizedBox(height: 6),
        ],
        if (pick == null) ...[
          const Muted('أو اكتب قرارك بكلماتك:'),
          Row(children: [
            Expanded(child: TextField(controller: own, textDirection: TextDirection.ltr, decoration: const InputDecoration(border: OutlineInputBorder()))),
            IconButton.filled(onPressed: busy ? null : _ownReply, icon: const Icon(Icons.send_rounded)),
          ]),
        ],
        if (ownResult != null) Panel(color: MC.tealSoft, padding: const EdgeInsets.all(10), child: Text(ownResult!)),
        const SizedBox(height: 6),
        for (final w in (t['words'] as List? ?? const []).whereType<Map>()) En('• ${w['en']} — ${w['ar']}', style: const TextStyle(color: MC.muted)),
      ],
      if (report != null)
        Panel(
          color: MC.goldPale,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Tx('📋 تقرير الأداء: ${report!['score']}%', style: display(20)),
            const SizedBox(height: 6),
            Text('${report!['summary_ar'] ?? ''}', style: const TextStyle(height: 1.6)),
            const SizedBox(height: 6),
            for (final x in (report!['strengths'] as List? ?? const [])) En('✅ $x'),
            for (final x in (report!['improve'] as List? ?? const [])) En('🔧 $x'),
            const SizedBox(height: 6),
            for (final x in (report!['key_phrases'] as List? ?? const [])) Row(children: [Expanded(child: En('💬 $x', style: const TextStyle(fontWeight: FontWeight.w700))), SpeakButton('$x')]),
          ]),
        ),
    ]);
  }
}
