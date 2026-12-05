import 'dart:math';

import 'package:flutter/material.dart';

import '../diff.dart';
import '../sounds_data.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';

// =====================================================================
// 🔤 مختبر الأصوات:
//   • دليل أصوات الإنجليزية مع الأزواج المتقاربة والكلمات الصعبة (5.8)
//   • النبر والتنغيم (4.7)
//   • ربط الكلمات في الكلام المتصل (4.7)
// =====================================================================

class SoundsScreen extends StatelessWidget {
  final int tab;
  const SoundsScreen({super.key, this.tab = 0});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        initialIndex: tab,
        child: Column(children: [
          Material(
            color: Colors.white,
            child: const TabBar(
              labelColor: MC.coral,
              indicatorColor: MC.coral,
              unselectedLabelColor: MC.muted,
              labelStyle: TextStyle(fontWeight: FontWeight.w800),
              tabs: [Tab(text: 'دليل الأصوات'), Tab(text: 'النبر والتنغيم'), Tab(text: 'ربط الكلمات')],
            ),
          ),
          const Expanded(child: TabBarView(children: [_Guide(), _Stress(), _Linking()])),
        ]),
      );
}

// ------------------------------------------------------------ دليل الأصوات
class _Guide extends StatelessWidget {
  const _Guide();
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final weak = s.weakSounds.map(soundById).whereType<Sound>().toList();
    return PageBody(children: [
      Panel(
        gradient: MG.candy,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Tx('أصوات الإنجليزية', style: display(22, weight: FontWeight.w800)),
          const Tx('الأصوات التي يصعب نطقها على المتحدّثين بالعربية، مع طريقة نطقها، وأزواج كلمات تدرّب أذنك على الفرق.',
              style: TextStyle(color: MC.body, fontSize: 13.5, height: 1.6)),
          if (weak.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Tx('أصوات تحتاج انتباهك (من تمارين النطق):', style: TextStyle(fontWeight: FontWeight.w800, color: MC.ink)),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final w in weak)
                ActionChip(
                  avatar: const Icon(Icons.priority_high_rounded, size: 16, color: MC.coral),
                  label: Text('${w.ipa}  ${w.ar}'),
                  onPressed: () => openSound(context, w),
                ),
            ]),
          ],
        ]),
      ),
      for (final g in soundGroups.entries) ...[
        SectionTitle(g.value),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final x in sounds.where((x) => x.group == g.key))
            Semantics(
              button: true,
              label: '${x.ar}، ${x.words.first}',
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => openSound(context, x),
                child: Container(
                  width: 104,
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: MS.soft,
                    border: s.soundMiss.containsKey(x.id) ? Border.all(color: MC.coral, width: 1.5) : null,
                  ),
                  child: Column(children: [
                    Directionality(textDirection: TextDirection.ltr, child: Text(x.ipa, style: enText(20, weight: FontWeight.w800, color: MC.violet))),
                    const SizedBox(height: 2),
                    Text(x.ar, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    Text(x.words.first, style: enText(12, color: MC.muted)),
                  ]),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 16),
      ],
    ]);
  }
}

/// يفتح صفحة صوت واحد
void openSound(BuildContext context, Sound x) => openPage(context, '${x.ipa} · ${x.ar}', SoundPage(sound: x));

class SoundPage extends StatefulWidget {
  final Sound sound;
  const SoundPage({super.key, required this.sound});
  @override
  State<SoundPage> createState() => _SoundPageState();
}

class _SoundPageState extends State<SoundPage> {
  final _rnd = Random();
  // اختبار الأذن: نسمعك كلمة من زوج وتختار أيّهما
  (String, String)? pair;
  String? played, picked;
  int right = 0, total = 0;
  // تسجيل كلمة صعبة
  String? rec, heard;
  bool listening = false;

  Sound get x => widget.sound;

  @override
  void dispose() {
    Voice.I.stopListening();
    Voice.I.stopSpeaking();
    super.dispose();
  }

  void nextEar() {
    if (x.pairs.isEmpty) return;
    final p = x.pairs[_rnd.nextInt(x.pairs.length)];
    final w = _rnd.nextBool() ? p.$1 : p.$2;
    setState(() {
      pair = p;
      played = w;
      picked = null;
    });
    Voice.I.say(w);
  }

  void pick(String w) {
    if (picked != null) return;
    setState(() {
      picked = w;
      total++;
      if (w == played) right++;
    });
    if (total == 6) {
      AppScope.read(context).logSkill('listen', right / total * 100, 'sounds');
    }
  }

  Future<void> say(String w) async {
    if (listening) {
      await Voice.I.stopListening();
      setState(() => listening = false);
      return;
    }
    setState(() {
      rec = w;
      heard = null;
    });
    final ok = await Voice.I.listen(
      pauseFor: const Duration(seconds: 2),
      onText: (t, done) {
        if (!mounted) return;
        setState(() {
          heard = t;
          if (done) listening = false;
        });
      },
      onStop: () {
        if (mounted) setState(() => listening = false);
      },
    );
    if (!mounted) return;
    if (!ok) {
      snack(context, 'الميكروفون غير متاح على هذا الجهاز. استمع وقلّد بصوت عالٍ.');
    } else {
      setState(() => listening = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ok = rec != null && heard != null && heard!.isNotEmpty ? compareText(rec!, heard!).percent >= 100 : null;
    return PageBody(children: [
      Panel(
        gradient: MG.candy,
        child: Row(children: [
          Container(
            width: 84,
            height: 84,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: Directionality(textDirection: TextDirection.ltr, child: Text(x.ipa, style: enText(26, weight: FontWeight.w800, color: MC.violet))),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(x.ar, style: display(20, weight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(x.how, style: const TextStyle(height: 1.6, color: MC.body)),
            ]),
          ),
        ]),
      ),
      Panel(
        color: MC.coralSoft,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.warning_amber_rounded, color: MC.coral),
          const SizedBox(width: 8),
          Expanded(child: Text('الخطأ الشائع: ${x.trap}', style: const TextStyle(height: 1.6, fontWeight: FontWeight.w600))),
        ]),
      ),
      const SectionTitle('استمع إلى الأمثلة'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final w in x.words)
          ActionChip(avatar: const Icon(Icons.volume_up_rounded, size: 16), label: Text(w, style: enText(15)), onPressed: () => Voice.I.say(w)),
      ]),
      if (x.pairs.isNotEmpty) ...[
        const SizedBox(height: 18),
        const SectionTitle('أزواج متقاربة'),
        const Muted('كلمتان تختلفان في هذا الصوت وحده. استمع إليهما متتاليتين.', size: 13),
        const SizedBox(height: 8),
        for (final p in x.pairs)
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(children: [
              Expanded(child: TextButton.icon(onPressed: () => Voice.I.say(p.$1), icon: const Icon(Icons.volume_up_rounded), label: Text(p.$1, style: enText(17, weight: FontWeight.w700)))),
              const Text('↔', style: TextStyle(color: MC.muted, fontSize: 18)),
              Expanded(child: TextButton.icon(onPressed: () => Voice.I.say(p.$2), icon: const Icon(Icons.volume_up_rounded), label: Text(p.$2, style: enText(17, weight: FontWeight.w700)))),
            ]),
          ),
        const SizedBox(height: 8),
        Panel(
          color: MC.tealSoft,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Icon(Icons.hearing_rounded, color: MC.teal),
              const SizedBox(width: 8),
              const Expanded(child: Tx('اختبر أذنك: سنقول كلمة، فأيّ الكلمتين سمعت؟', style: TextStyle(fontWeight: FontWeight.w800))),
              if (total > 0) Pill('$right / $total', bg: Colors.white, fg: MC.teal),
            ]),
            const SizedBox(height: 10),
            if (pair == null)
              FilledButton.icon(onPressed: nextEar, icon: const Icon(Icons.play_arrow_rounded), label: const Tx('ابدأ'))
            else ...[
              Row(children: [
                for (final w in [pair!.$1, pair!.$2])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: picked == null ? Colors.white : (w == played ? MC.ok.withValues(alpha: 0.18) : (w == picked ? MC.bad.withValues(alpha: 0.15) : Colors.white)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () => pick(w),
                        child: Text(w, style: enText(18, weight: FontWeight.w700)),
                      ),
                    ),
                  ),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                TextButton.icon(onPressed: () => Voice.I.say(played!), icon: const Icon(Icons.replay_rounded), label: const Tx('أعد')),
                const Spacer(),
                if (picked != null) FilledButton(onPressed: nextEar, child: const Tx('التالي')),
              ]),
            ],
          ]),
        ),
      ],
      const SizedBox(height: 10),
      const SectionTitle('كلمات صعبة: قلها بصوتك'),
      for (final w in x.hard)
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(children: [
            Expanded(child: Text(w, style: enText(18, weight: FontWeight.w700))),
            if (rec == w && ok != null)
              Icon(ok ? Icons.check_circle_rounded : Icons.cancel_rounded, color: ok ? MC.ok : MC.bad),
            IconButton(tooltip: 'استمع', onPressed: () => Voice.I.say(w), icon: const Icon(Icons.volume_up_rounded)),
            IconButton(
              tooltip: 'قلها بصوتك',
              onPressed: () => say(w),
              icon: Icon(listening && rec == w ? Icons.stop_circle_rounded : Icons.mic_rounded, color: MC.coral),
            ),
          ]),
        ),
      if (rec != null && heard != null && heard!.isNotEmpty)
        Muted('سمع التطبيق: «$heard»', size: 13),
    ]);
  }
}

// ------------------------------------------------------------ النبر والتنغيم
class _Stress extends StatefulWidget {
  const _Stress();
  @override
  State<_Stress> createState() => _StressState();
}

class _StressState extends State<_Stress> {
  late final List<StressWord> quiz = (List.of(stressWords)..shuffle()).take(8).toList();
  int i = 0, right = 0;
  int? picked;
  bool done = false;

  void pick(int k) {
    if (picked != null) return;
    final w = quiz[i];
    setState(() {
      picked = k;
      if (k == w.stress) right++;
    });
    Voice.I.say(w.word);
  }

  void next() {
    if (i < quiz.length - 1) {
      setState(() {
        i++;
        picked = null;
      });
    } else {
      setState(() => done = true);
      final s = AppScope.read(context);
      s.logSkill('speak', right / quiz.length * 100, 'stress');
      s.addXp(8);
    }
  }

  Widget _syl(StressWord w, {bool showStress = true}) => Directionality(
        textDirection: TextDirection.ltr,
        child: Wrap(spacing: 4, children: [
          for (final (k, sy) in w.syl.indexed)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: showStress && k == w.stress ? MC.coral : MC.line.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(showStress && k == w.stress ? sy.toUpperCase() : sy,
                  style: enText(showStress && k == w.stress ? 17 : 15, weight: FontWeight.w700, color: showStress && k == w.stress ? Colors.white : MC.ink)),
            ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final w = quiz[i];
    return PageBody(children: [
      Panel(
        gradient: MG.candy,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Tx('النبر: أي مقطع يُقال بقوة؟', style: display(20, weight: FontWeight.w800)),
          const Tx('النبر الخاطئ يجعل الكلمة غير مفهومة حتى لو نطقت حروفها صحيحة. المقطع المنبور أعلى وأطول وأوضح.',
              style: TextStyle(color: MC.body, height: 1.6, fontSize: 13.5)),
        ]),
      ),
      const SectionTitle('قواعد تساعدك'),
      for (final r in stressRules)
        Panel(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.$1, style: const TextStyle(fontWeight: FontWeight.w800, color: MC.violet)),
            const SizedBox(height: 2),
            Text(r.$2, style: const TextStyle(height: 1.6)),
          ]),
        ),
      const SectionTitle('تدريب: اختر المقطع المنبور'),
      Panel(
        child: done
            ? Column(children: [
                ScoreRing('$right/${quiz.length}', right / quiz.length),
                const SizedBox(height: 10),
                Text(right >= 6 ? 'أذن ممتازة للنبر! 👏' : 'راجع القواعد أعلاه ثم أعد المحاولة.', style: const TextStyle(fontWeight: FontWeight.w700)),
              ])
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Muted('${i + 1} من ${quiz.length}', size: 12),
                  const Spacer(),
                  IconButton(tooltip: 'استمع', onPressed: () => Voice.I.say(w.word), icon: const Icon(Icons.volume_up_rounded)),
                ]),
                Center(child: Text(w.word, style: enText(28, weight: FontWeight.w800))),
                if (w.note.isNotEmpty) Center(child: Muted(w.note, size: 12.5)),
                const SizedBox(height: 12),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    for (final (k, sy) in w.syl.indexed)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: picked == null
                                ? Colors.white
                                : (k == w.stress ? MC.ok.withValues(alpha: 0.18) : (k == picked ? MC.bad.withValues(alpha: 0.15) : Colors.white)),
                          ),
                          onPressed: () => pick(k),
                          child: Text(sy, style: enText(17, weight: FontWeight.w700)),
                        ),
                      ),
                  ]),
                ),
                if (picked != null) ...[
                  const SizedBox(height: 12),
                  Center(child: _syl(w)),
                  const SizedBox(height: 10),
                  FilledButton(onPressed: next, child: Text(i < quiz.length - 1 ? 'التالي' : 'النتيجة')),
                ],
              ]),
      ),
      const SectionTitle('نبر الجملة'),
      for (final l in sentenceStress)
        Panel(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Directionality(textDirection: TextDirection.ltr, child: Text(l.$1, style: enText(17, weight: FontWeight.w700)))),
              IconButton(tooltip: 'استمع', onPressed: () => Voice.I.say(l.$1.toLowerCase()), icon: const Icon(Icons.volume_up_rounded)),
            ]),
            Text(l.$2, style: const TextStyle(color: MC.muted, height: 1.5, fontSize: 13)),
          ]),
        ),
      const SectionTitle('التنغيم: صعود الصوت وهبوطه'),
      for (final t in toneLines)
        Panel(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Icon(
              t.tone == 'fall' ? Icons.south_east_rounded : (t.tone == 'rise' ? Icons.north_east_rounded : Icons.swap_vert_rounded),
              color: t.tone == 'fall' ? MC.violet : (t.tone == 'rise' ? MC.teal : MC.peach),
              semanticLabel: t.tone == 'fall' ? 'نغمة هابطة' : (t.tone == 'rise' ? 'نغمة صاعدة' : 'هبوط ثم صعود'),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Directionality(textDirection: TextDirection.ltr, child: Text(t.en, style: enText(16.5, weight: FontWeight.w700))),
                Text(t.ar, style: const TextStyle(color: MC.muted, fontSize: 13)),
              ]),
            ),
            IconButton(tooltip: 'استمع', onPressed: () => Voice.I.say(t.en), icon: const Icon(Icons.volume_up_rounded)),
          ]),
        ),
    ]);
  }
}

// ------------------------------------------------------------ ربط الكلمات
class _Linking extends StatefulWidget {
  const _Linking();
  @override
  State<_Linking> createState() => _LinkingState();
}

class _LinkingState extends State<_Linking> {
  int? recIdx;
  String heard = '';
  bool listening = false;

  @override
  void dispose() {
    Voice.I.stopListening();
    super.dispose();
  }

  Future<void> rec(int i) async {
    if (listening) {
      await Voice.I.stopListening();
      setState(() => listening = false);
      return;
    }
    setState(() {
      recIdx = i;
      heard = '';
    });
    final ok = await Voice.I.listen(
      pauseFor: const Duration(seconds: 2),
      onText: (t, done) {
        if (!mounted) return;
        setState(() {
          heard = t;
          if (done) listening = false;
        });
      },
      onStop: () {
        if (mounted) setState(() => listening = false);
      },
    );
    if (!mounted) return;
    if (!ok) {
      snack(context, 'الميكروفون غير متاح هنا؛ استمع وكرّر بصوت عالٍ.');
    } else {
      setState(() => listening = true);
    }
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        Panel(
          gradient: MG.candy,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Tx('ربط الكلمات', style: display(20, weight: FontWeight.w800)),
            const Tx('في الكلام الطبيعي لا تُنطق الكلمات منفصلة؛ بل تتصل وتختزل. فهم ذلك يحسّن استماعك قبل نطقك.',
                style: TextStyle(color: MC.body, height: 1.6, fontSize: 13.5)),
          ]),
        ),
        for (final (i, l) in linkLines.indexed)
          Panel(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text.rich(TextSpan(children: [
                      TextSpan(text: l.written, style: enText(17, weight: FontWeight.w700)),
                      const TextSpan(text: '   →   ', style: TextStyle(color: MC.muted)),
                      TextSpan(text: l.linked, style: enText(17, weight: FontWeight.w800, color: MC.coral)),
                    ])),
                  ),
                ),
                IconButton(tooltip: 'استمع', onPressed: () => Voice.I.say(l.written), icon: const Icon(Icons.volume_up_rounded)),
                IconButton(
                  tooltip: 'قلها بصوتك',
                  onPressed: () => rec(i),
                  icon: Icon(listening && recIdx == i ? Icons.stop_circle_rounded : Icons.mic_rounded, color: MC.coral),
                ),
              ]),
              Text(l.rule, style: const TextStyle(color: MC.muted, fontSize: 13, height: 1.5)),
              if (recIdx == i && heard.isNotEmpty)
                Builder(builder: (_) {
                  final r = compareText(l.written, heard);
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      r.percent >= 100 ? 'ممتاز! فُهمت جملتك كاملة ✓' : 'سُمعت: «$heard». حاول ربط الكلمات بسلاسة أكثر.',
                      style: TextStyle(color: r.percent >= 100 ? MC.ok : MC.coral, fontWeight: FontWeight.w700),
                    ),
                  );
                }),
            ]),
          ),
      ]);
}
