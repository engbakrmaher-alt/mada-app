import 'dart:convert';

import 'package:flutter/material.dart';

import '../ai.dart';
import '../prompts.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

// =====================================================================
// ☀️ كلمة اليوم والتحدي اليومي: يُطلبان مرة واحدة كل يوم ويُحفظان.
// =====================================================================

/// يجلب محتوى اليوم من الذاكرة، أو من الذكاء الاصطناعي مرة واحدة
Future<Map?> _daily(AppState s, String kind, String prompt) async {
  final key = '$kind:${dayKey()}';
  final c = s.cache[key];
  if (c != null) {
    try {
      return jsonDecode(c) as Map;
    } catch (_) {}
  }
  final r = await AiService(s.settings).askJson(prompt, quick: true);
  if (r is! Map) return null;
  s.putCache(key, jsonEncode(r));
  return r;
}

class WordOfDayCard extends StatefulWidget {
  const WordOfDayCard({super.key});
  @override
  State<WordOfDayCard> createState() => _WordOfDayCardState();
}

class _WordOfDayCardState extends State<WordOfDayCard> {
  Map? w;
  bool failed = false, saved = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final s = AppScope.read(context);
    setState(() => failed = false);
    try {
      final r = await _daily(s, 'wod', Prompts.wordOfDay(s.profile ?? Profile(), s.avoidList(80)));
      if (mounted) setState(() => w = r);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final x = w;
    return Container(
      padding: const EdgeInsets.all(18),
      constraints: const BoxConstraints(minHeight: 190),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: MS.soft),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(color: MC.tealSoft, borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.wb_sunny_rounded, color: MC.teal, size: 18),
          ),
          const SizedBox(width: 8),
          Expanded(child: Tx('كلمة اليوم', style: display(15))),
          if (x != null) SpeakButton('${x['word']}'),
        ]),
        const SizedBox(height: 10),
        if (x == null && !failed)
          const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
        else if (x == null)
          TextButton.icon(onPressed: _load, icon: const Icon(Icons.refresh_rounded), label: const Tx('تعذّر التحميل، أعد المحاولة'))
        else ...[
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${x['word']}', textDirection: TextDirection.ltr, style: enText(28, color: MC.deep, weight: FontWeight.w700)),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('${x['pos'] ?? ''}', style: const TextStyle(color: MC.muted, fontSize: 12)),
            ),
          ]),
          Text('${x['ar'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700, color: MC.teal, fontSize: 15)),
          const SizedBox(height: 8),
          En('${x['example'] ?? ''}', style: enText(14, color: MC.body)),
          if (AppScope.of(context).settings.showTranslation) Muted('${x['example_ar'] ?? ''}', size: 12.5),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              onPressed: saved
                  ? null
                  : () {
                      AppScope.read(context).addWords([Word.fromAi(x)]);
                      setState(() => saved = true);
                    },
              icon: Icon(saved ? Icons.bookmark_rounded : Icons.bookmark_add_outlined),
              label: Text(saved ? 'محفوظة' : 'احفظها'),
            ),
          ),
        ],
      ]),
    );
  }
}

class ChallengeCard extends StatefulWidget {
  const ChallengeCard({super.key});
  @override
  State<ChallengeCard> createState() => _ChallengeCardState();
}

class _ChallengeCardState extends State<ChallengeCard> {
  Map? q;
  int? picked;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final s = AppScope.read(context);
    setState(() => failed = false);
    try {
      final r = await _daily(s, 'chal', Prompts.dailyChallenge(s.profile ?? Profile()));
      final done = s.cache['chal_done:${dayKey()}'];
      if (mounted) {
        setState(() {
          q = r;
          picked = done == null ? null : int.tryParse(done);
        });
      }
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  void _pick(int k) {
    if (picked != null || q == null) return;
    final s = AppScope.read(context);
    final ans = (q!['answer'] as num?)?.toInt() ?? 0;
    setState(() => picked = k);
    s.putCache('chal_done:${dayKey()}', '$k');
    if (k == ans) {
      s.addXp(10);
      snack(context, 'إجابة صحيحة! +10 نقاط');
    } else {
      final opts = ((q!['options'] as List?) ?? []).map((e) => '$e').toList();
      s.addMistake('grammar', '${q!['q']}'.replaceAll('___', k < opts.length ? opts[k] : '___'),
          '${q!['q']}'.replaceAll('___', ans < opts.length ? opts[ans] : '___'), '${q!['why_ar'] ?? ''}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final x = q;
    final opts = ((x?['options'] as List?) ?? []).map((e) => '$e').toList();
    final ans = (x?['answer'] as num?)?.toInt() ?? 0;
    return Container(
      padding: const EdgeInsets.all(18),
      constraints: const BoxConstraints(minHeight: 190),
      decoration: BoxDecoration(gradient: MG.ocean, borderRadius: BorderRadius.circular(24), boxShadow: MS.glow(MC.deep)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.bolt_rounded, color: MC.goldLight, size: 18),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(x == null ? 'تحدّي اليوم' : 'تحدّي اليوم · ${x['title_ar'] ?? ''}', style: display(15, color: Colors.white))),
          const Pill('+10', bg: MC.goldLight, fg: MC.night),
        ]),
        const SizedBox(height: 12),
        if (x == null && !failed)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
          )
        else if (x == null)
          TextButton.icon(
            onPressed: _load,
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            icon: const Icon(Icons.refresh_rounded),
            label: const Tx('تعذّر التحميل، أعد المحاولة'),
          )
        else ...[
          En('${x['q']}', style: enText(16, color: Colors.white, weight: FontWeight.w600)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final (k, o) in opts.indexed)
              Material(
                color: picked == null
                    ? Colors.white.withValues(alpha: 0.12)
                    : (k == ans ? MC.mint : (k == picked ? MC.coral : Colors.white.withValues(alpha: 0.08))),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _pick(k),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    child: Text(o, textDirection: TextDirection.ltr, style: enText(14.5, color: Colors.white)),
                  ),
                ),
              ),
          ]),
          if (picked != null) ...[
            const SizedBox(height: 10),
            Text('${x['why_ar'] ?? ''}', style: const TextStyle(color: MC.tealText, height: 1.6, fontSize: 13)),
          ],
        ],
      ]),
    );
  }
}
