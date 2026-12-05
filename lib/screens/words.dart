import 'dart:math';

import 'package:flutter/material.dart';

import '../characters.dart';

import '../ai.dart';
import '../prompts.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

class WordsScreen extends StatefulWidget {
  const WordsScreen({super.key});
  @override
  State<WordsScreen> createState() => _WordsScreenState();
}

class _WordsScreenState extends State<WordsScreen> {
  final _rnd = Random();
  List<Word> fresh = [];
  bool loading = false, saved = false;
  String err = '';

  Word? qWord;
  List<Word> qOpts = [];
  String? picked;
  String tagFilter = ''; // تصفية «قاموسي» حسب الوسم
  String search = '';

  static const presetTags = ['عمل', 'سفر', 'يومية', 'صعبة', 'اجتماعات', 'تعبيرات', 'آيلتس'];

  /// اختيار وسوم الكلمة
  Future<void> tagWord(Word w) async {
    final sel = w.tags.toSet();
    final custom = TextEditingController();
    final all = {...presetTags, ...AppScope.read(context).words.expand((x) => x.tags)}.toList();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text('وسوم «${w.word}»', textDirection: TextDirection.rtl),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final t in all)
                FilterChip(
                  label: Text(t),
                  selected: sel.contains(t),
                  onSelected: (v) => set(() => v ? sel.add(t) : sel.remove(t)),
                ),
            ]),
            const SizedBox(height: 10),
            TextField(controller: custom, decoration: const InputDecoration(hintText: 'وسم جديد (اختياري)')),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Tx('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Tx('احفظ')),
          ],
        ),
      ),
    );
    if (ok == true && mounted) {
      if (custom.text.trim().isNotEmpty) sel.add(custom.text.trim());
      AppScope.read(context).updateWord(w.withTags(sel.toList()));
    }
    custom.dispose();
  }

  Future<void> generate() async {
    final s = AppScope.read(context);
    setState(() {
      loading = true;
      err = '';
    });
    try {
      final avoid = s.avoidList();
      final theme = Prompts.themes[_rnd.nextInt(Prompts.themes.length)];
      final r = await AiService(s.settings)
          .askJson(Prompts.words(s.profile ?? Profile(), avoid, theme), quick: true);
      final List list = r is List ? r : ((r is Map ? r['words'] : null) as List? ?? []);
      final avoidSet = avoid.map((e) => e.toLowerCase()).toSet();
      fresh = list
          .whereType<Map>()
          .map(Word.fromAi)
          .where((w) => w.word.isNotEmpty && !avoidSet.contains(w.word.toLowerCase()))
          .take(5)
          .toList();
      s.markSeen(fresh.map((w) => w.word));
      if (fresh.isEmpty) err = 'الكلمات المقترحة مكرّرة. اضغط مرة أخرى.';
      saved = false;
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void saveFresh() {
    final s = AppScope.read(context);
    s.addWords(fresh);
    final msg = s.done('words') ? 'حُفظت في قاموسك ✓' : s.award(10, 'words');
    snack(context, msg);
    setState(() {
      saved = true;
      qWord = null;
    });
  }

  void _makeQuiz(List<Word> all) {
    final a = all[_rnd.nextInt(all.length)];
    final others = (List<Word>.from(all)..remove(a))..shuffle(_rnd);
    qWord = a;
    qOpts = [a, ...others.take(3)]..shuffle(_rnd);
    picked = null;
  }

  void pick(Word w) {
    if (picked != null) return;
    setState(() => picked = w.word);
    if (w.word == qWord!.word) AppScope.read(context).addXp(2);
    Future.delayed(const Duration(milliseconds: 1100), () {
      if (mounted) setState(() => qWord = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    if (qWord == null && s.words.length >= 4) _makeQuiz(s.words);
    final tags = {for (final w in s.words) ...w.tags}.toList()..sort();
    final mine = s.words.reversed
        .where((w) => tagFilter.isEmpty || (tagFilter == '—' ? w.tags.isEmpty : w.tags.contains(tagFilter)))
        .where((w) => search.isEmpty || '${w.word} ${w.ar}'.toLowerCase().contains(search.toLowerCase()))
        .take(120)
        .toList();

    return PageBody(children: [
      const ImageBanner(
        image: Img.vocab,
        title: 'كلماتي',
        desc: 'خمس كلمات جديدة كل يوم وفق هدفك ومجال عملك، ومراجعة لما حفظته.',
        height: 140,
      ),
      const SizedBox(height: 16),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (fresh.isEmpty) const Muted('اضغط الزر لتظهر كلمات اليوم.'),
          for (final w in fresh) WordTile(w),
          const SizedBox(height: 12),
          Wrap(spacing: 10, runSpacing: 10, children: [
            FilledButton.icon(
              onPressed: loading ? null : generate,
              icon: loading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.auto_awesome),
              label: Text(loading ? 'جارٍ اختيار كلماتك…' : (fresh.isEmpty ? 'أظهر كلمات اليوم' : 'كلمات أخرى')),
            ),
            if (fresh.isNotEmpty && !saved)
              OutlinedButton.icon(onPressed: saveFresh, icon: const Icon(Icons.check), label: const Tx('حفظتها')),
          ]),
          ErrorText(err),
        ]),
      ),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const H2('اختبر نفسك'),
          if (qWord == null)
            const Muted('عندما تحفظ أربع كلمات أو أكثر، سيظهر هنا اختبار سريع.')
          else ...[
            const Muted('ما الكلمة الإنجليزية التي تعني:'),
            const SizedBox(height: 4),
            Text(qWord!.ar, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            LayoutBuilder(builder: (context, c) {
              final w = (c.maxWidth - 8) / 2;
              return Wrap(spacing: 8, runSpacing: 8, children: [
                for (final o in qOpts)
                  SizedBox(
                    width: w,
                    child: _QuizOption(
                      word: o.word,
                      state: picked == null
                          ? 0
                          : o.word == qWord!.word
                              ? 1
                              : (o.word == picked ? -1 : 0),
                      onTap: () => pick(o),
                    ),
                  ),
              ]);
            }),
          ],
        ]),
      ),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          H2('قاموسي${s.words.isEmpty ? '' : ' (${s.words.length})'}'),
          if (s.words.isNotEmpty) ...[
            TextField(
              onChanged: (v) => setState(() => search = v),
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'ابحث في كلماتك…', isDense: true),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              ChoiceChip(label: const Tx('الكل'), selected: tagFilter.isEmpty, onSelected: (_) => setState(() => tagFilter = '')),
              for (final t in tags) ChoiceChip(label: Text(t), selected: tagFilter == t, onSelected: (_) => setState(() => tagFilter = t)),
              ChoiceChip(label: const Tx('بلا وسم'), selected: tagFilter == '—', onSelected: (_) => setState(() => tagFilter = '—')),
            ]),
            const SizedBox(height: 8),
          ],
          if (mine.isEmpty) const Muted('ستجتمع هنا الكلمات التي تحفظها.'),
          for (final w in mine)
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              WordTile(w, onDelete: () => s.removeWord(w)),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  for (final t in w.tags) Pill(t, bg: MC.peachSoft, fg: MC.peach),
                  TextButton.icon(
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                    onPressed: () => tagWord(w),
                    icon: const Icon(Icons.sell_rounded, size: 16),
                    label: Text(w.tags.isEmpty ? 'أضف وسمًا' : 'الوسوم'),
                  ),
                ]),
              ),
            ]),
        ]),
      ),
    ]);
  }
}

class _QuizOption extends StatelessWidget {
  final String word;
  final int state; // 1 صح، -1 غلط، 0 عادي
  final VoidCallback onTap;
  const _QuizOption({required this.word, required this.state, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bg = state == 1 ? AppColors.ok : (state == -1 ? AppColors.bad : null);
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: bg != null ? Colors.white : null,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      ),
      child: Text(word, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 17)),
    );
  }
}
