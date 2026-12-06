import 'dart:math';

import 'package:flutter/material.dart';

import '../characters.dart';

import '../ai.dart';
import '../diff.dart';
import '../prompts.dart';
import '../sounds_data.dart';
import 'sounds.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';

/// تمرين النطق: اقرا الجملة بصوتك، والتطبيق يقولك أنهي كلمات متفهمتش.
class PronounceScreen extends StatefulWidget {
  const PronounceScreen({super.key});
  @override
  State<PronounceScreen> createState() => _PronounceScreenState();
}

class _PronounceScreenState extends State<PronounceScreen> {
  final _rnd = Random();
  List<Map> items = [];
  int i = 0;
  bool loading = false, listening = false, tipsLoading = false, finished = false;
  String err = '', heard = '';
  DiffResult? res;
  List<Map> tips = [];
  String pattern = '';
  List<String> weak = []; // الأصوات المرجّح أنها سبب الخطأ
  final scores = <int>[];

  String get en => '${items[i]['en'] ?? ''}';

  @override
  void dispose() {
    Voice.I.stopListening();
    Voice.I.stopSpeaking();
    super.dispose();
  }

  Future<void> load() async {
    final s = AppScope.read(context);
    setState(() {
      loading = true;
      err = '';
    });
    try {
      final theme = Prompts.themes[_rnd.nextInt(Prompts.themes.length)];
      final r = await AiService(s.settings)
          .askJson(Prompts.sentences(s.profile ?? Profile(), 'pronounce', theme), quick: true);
      final List list = r is List ? r : ((r is Map ? r['sentences'] : null) as List? ?? []);
      items = list.whereType<Map>().where((m) => '${m['en'] ?? ''}'.trim().isNotEmpty).toList();
      i = 0;
      _reset();
      finished = false;
      scores.clear();
      if (items.isEmpty) err = 'لم تصل الجمل. حاول مرة أخرى.';
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _reset() {
    res = null;
    heard = '';
    tips = [];
    pattern = '';
    weak = [];
  }

  void _evaluate() {
    if (res != null || heard.trim().isEmpty) return;
    final r = compareText(en, heard);
    scores.add(r.percent);
    final ids = <String>{for (final w in r.missed) ...guessSounds(w)}.toList();
    AppScope.read(context).logSounds(ids);
    setState(() {
      res = r;
      weak = ids;
    });
  }

  Future<void> record() async {
    if (listening) {
      await Voice.I.stopListening();
      if (mounted) setState(() => listening = false);
      _evaluate();
      return;
    }
    setState(() {
      _reset();
      err = '';
    });
    final ok = await Voice.I.listen(
      pauseFor: const Duration(seconds: 3),
      onText: (t, isFinal) {
        if (!mounted) return;
        setState(() => heard = t);
        if (isFinal) {
          setState(() => listening = false);
          _evaluate();
        }
      },
      onStop: () {
        if (!mounted) return;
        setState(() => listening = false);
        _evaluate();
      },
    );
    if (!mounted) return;
    setState(() {
      listening = ok;
      if (!ok) err = 'الميكروفون غير متاح هنا. جرّب من متصفح كروم أو من الهاتف.';
    });
  }

  Future<void> explain() async {
    final s = AppScope.read(context);
    setState(() => tipsLoading = true);
    try {
      final r = await AiService(s.settings)
          .askJson(Prompts.pronDiag(s.profile ?? Profile(), en, res!.missed.take(6).toList()), quick: true);
      if (r is Map && r['words'] is List) {
        tips = (r['words'] as List).whereType<Map>().toList();
        pattern = '${r['pattern_ar'] ?? ''}';
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => tipsLoading = false);
    }
  }

  void next() {
    if (i < items.length - 1) {
      setState(() {
        i++;
        _reset();
      });
      return;
    }
    final s = AppScope.read(context);
    final avg = scores.isEmpty ? 0 : (scores.reduce((a, b) => a + b) / scores.length).round();
    s.addHistory('pron', '$avg%');
    s.addXp(10);
    snack(context, '+10 نقاط 🗣️');
    setState(() => finished = true);
  }

  @override
  Widget build(BuildContext context) {
    final avg = scores.isEmpty ? 0 : (scores.reduce((a, b) => a + b) / scores.length).round();
    return PageBody(children: [
      const ImageBanner(
        image: Img.pronounce,
        title: 'النطق',
        desc: 'استمع إلى الجملة ثم اقرأها بصوتك، وستظهر الكلمات غير الواضحة باللون الأحمر.',
        height: 140,
      ),
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: TextButton.icon(
          onPressed: () => openPage(context, 'مختبر الأصوات', const SoundsScreen()),
          icon: const Icon(Icons.record_voice_over_rounded),
          label: const Tx('مختبر الأصوات: دليل الأصوات والنبر والتنغيم'),
        ),
      ),
      const SizedBox(height: 6),
      if (items.isEmpty || finished)
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (finished) ...[
              BigScore('$avg%', 'متوسط وضوح نطقك'),
              const SizedBox(height: 14),
            ],
            FilledButton.icon(
              onPressed: loading ? null : load,
              icon: loading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.graphic_eq),
              label: Text(loading ? 'جارٍ تجهيز الجمل…' : (finished ? 'خمس جمل جديدة' : 'ابدأ (خمس جمل)')),
            ),
            ErrorText(err),
          ]),
        )
      else
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Muted('الجملة ${i + 1} من ${items.length}'),
            const SizedBox(height: 14),
            if (res == null)
              En(en, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, height: 1.4))
            else
              DiffView(words: res!.target),
            const SizedBox(height: 6),
            if (AppScope.of(context).settings.showTranslation) Muted('${items[i]['ar'] ?? ''}'),
            const SizedBox(height: 16),
            Wrap(spacing: 10, runSpacing: 10, children: [
              OutlinedButton.icon(onPressed: () => Voice.I.say(en), icon: const Icon(Icons.volume_up), label: const Tx('استمع')),
              OutlinedButton.icon(
                  onPressed: () => Voice.I.say(en, slow: true),
                  icon: const Icon(Icons.slow_motion_video),
                  label: const Tx('أبطأ')),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: AppColors.stamp, foregroundColor: Colors.white),
                onPressed: record,
                icon: Icon(listening ? Icons.stop : Icons.mic),
                label: Text(listening ? 'إيقاف' : (res == null ? 'اقرأ بصوتك' : 'حاول مجددًا')),
              ),
            ]),
            if (heard.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Muted('ما سمعه التطبيق:'),
              En(heard, style: TextStyle(color: mutedOf(context))),
            ],
            if (res != null) ...[
              const SizedBox(height: 14),
              BigScore('${res!.percent}%', res!.percent == 100 ? 'نطق واضح جدًا 👏' : 'الكلمات الحمراء تحتاج إلى نطق أوضح'),
              const SizedBox(height: 12),
              if (res!.missed.isNotEmpty) ...[
                const Tx('حرفًا بحرف: الأحمر ما لم يصل بوضوح', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 6),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final w in res!.missed.take(6)) _LetterChip(word: w, heard: closestHeard(w, heard)),
                ]),
                const SizedBox(height: 12),
              ],
              if (res!.missed.isNotEmpty && tips.isEmpty)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OutlinedButton.icon(
                    onPressed: tipsLoading ? null : explain,
                    icon: const Icon(Icons.lightbulb_outline),
                    label: Text(tipsLoading ? 'جارٍ الشرح…' : 'كيف أنطق هذه الكلمات؟'),
                  ),
                ),
              if (weak.isNotEmpty) ...[
                const SizedBox(height: 4),
                const Tx('أصوات قد تكون سبب الخطأ (اضغط للتدريب):', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final id in weak)
                    if (soundById(id) != null)
                      ActionChip(
                        label: Text('${soundById(id)!.ipa} ${soundById(id)!.ar}', style: const TextStyle(fontSize: 12.5)),
                        onPressed: () => openSound(context, soundById(id)!),
                      ),
                ]),
                const SizedBox(height: 8),
              ],
              if (pattern.isNotEmpty)
                Panel(color: MC.goldPale, padding: const EdgeInsets.all(12), child: Text(pattern, style: const TextStyle(height: 1.6))),
              for (final t in tips) _WordDiag(t),
              const SizedBox(height: 14),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton(onPressed: next, child: Text(i < items.length - 1 ? 'الجملة التالية' : 'إنهاء')),
              ),
            ],
            ErrorText(err),
          ]),
        ),
    ]);
  }
}


/// تشخيص كلمة: النطق الصوتي، والمقاطع مع المنبور منها، والأصوات الصعبة
class _WordDiag extends StatelessWidget {
  final Map t;
  const _WordDiag(this.t);
  @override
  Widget build(BuildContext context) {
    final syl = ((t['syllables'] as List?) ?? []).map((e) => '$e').toList();
    final st = int.tryParse('${t['stress']}') ?? -1;
    final ids = ((t['sounds'] as List?) ?? []).map((e) => '$e').toList();
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: MC.bg, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, children: [
                Text('${t['word'] ?? ''}', style: enText(19, weight: FontWeight.w800)),
                Text('${t['ipa'] ?? ''}', style: enText(15, color: MC.violet)),
              ]),
            ),
          ),
          SpeakButton('${t['word'] ?? ''}'),
        ]),
        if (syl.isNotEmpty)
          Directionality(
            textDirection: TextDirection.ltr,
            child: Wrap(spacing: 4, runSpacing: 4, children: [
              for (final (k, s) in syl.indexed)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: k == st ? MC.coral : Colors.white, borderRadius: BorderRadius.circular(9)),
                  child: Text(k == st ? s.toUpperCase() : s,
                      style: enText(14, weight: FontWeight.w700, color: k == st ? Colors.white : MC.ink)),
                ),
            ]),
          ),
        const SizedBox(height: 6),
        Text('${t['how_ar'] ?? ''}', style: const TextStyle(height: 1.6)),
        if (ids.isNotEmpty)
          Wrap(spacing: 6, children: [
            for (final id in ids)
              if (soundById(id) != null)
                TextButton(
                  onPressed: () => openSound(context, soundById(id)!),
                  child: Text('تدرّب على ${soundById(id)!.ipa}'),
                ),
          ]),
      ]),
    );
  }
}


/// كلمة ملوّنة حرفًا بحرف مع ما سمعه التطبيق تحتها
class _LetterChip extends StatelessWidget {
  final String word;
  final String? heard;
  const _LetterChip({required this.word, required this.heard});

  @override
  Widget build(BuildContext context) {
    final letters = letterDiff(word, heard);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => Voice.I.say(word, slow: true),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: MC.line)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (final (c, ok) in letters)
                Text(c,
                    style: enText(22,
                        weight: FontWeight.w800, color: ok ? MC.teal : const Color(0xFFE5484D))),
              const SizedBox(width: 6),
              const Icon(Icons.volume_up_rounded, size: 16, color: MC.muted),
            ]),
          ),
          Text(heard == null ? tr('لم يُسمع') : '${tr('سُمع')}: $heard', style: const TextStyle(fontSize: 11.5, color: MC.muted)),
        ]),
      ),
    );
  }
}
