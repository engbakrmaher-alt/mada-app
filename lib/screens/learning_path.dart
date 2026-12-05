import 'package:flutter/material.dart';

import '../characters.dart';
import '../placement_data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'grammar.dart';
import 'listen.dart';
import 'speak.dart';
import 'stories.dart';
import 'vocab.dart';
import 'write.dart';

// =====================================================================
// 🧭 مسارات التعلّم: المنهج وفق الإطار الأوروبي المرجعي (CEFR)
// من Pre-A1 إلى C2، وكل مستوى فيه ست وحدات مهارية.
// كل وحدة تفتح القسم المناسب، ويتكيّف محتواه تلقائيًا مع مستواك.
// =====================================================================

const _levelContent = {
  'pa1': 'الحروف والكلمات الأساسية',
  'a1': 'التعارف والجمل البسيطة',
  'a2': 'المحادثات اليومية',
  'b1': 'التعبير وفهم المواقف',
  'b2': 'النقاش والعمل والدراسة',
  'c1': 'التواصل المتقدّم',
  'c2': 'الاستخدام المتقدّم جدًا للغة',
};

class LearningPathScreen extends StatefulWidget {
  const LearningPathScreen({super.key});
  @override
  State<LearningPathScreen> createState() => _LearningPathScreenState();
}

class _LearningPathScreenState extends State<LearningPathScreen> {

  List<(String, String, IconData, Color, VoidCallback)> _units0(BuildContext context) => [
        ('المفردات', 'Vocabulary', Icons.style_rounded, MC.coral, () => openPage(context, 'المفردات', const VocabScreen())),
        ('القواعد', 'Grammar', Icons.account_tree_rounded, MC.teal, () => openPage(context, 'القواعد', const GrammarScreen())),
        ('الاستماع', 'Listening', Icons.headphones_rounded, MC.deep, () => openPage(context, 'الاستماع', const ListenScreen())),
        ('المحادثة', 'Speaking', Icons.mic_rounded, MC.mint, () => openPage(context, 'المحادثة', const SpeakScreen())),
        ('القراءة', 'Reading', Icons.auto_stories_rounded, MC.violet, () => openPage(context, 'مكتبة القراءة', const StoriesScreen())),
        ('الكتابة', 'Writing', Icons.edit_rounded, MC.goldDeep, () => openPage(context, 'الكتابة', const WriteScreen())),
      ];

  // لكل مستوى لوحة متحركة خاصة به
  static const _imgs = ['art:lvl0', 'art:lvl1', 'art:lvl2', 'art:lvl3', 'art:lvl4', 'art:lvl5', 'art:lvl6'];

  void _units(BuildContext context, String lv, bool current, AppState s) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(levelAr[lv] ?? lv, style: display(20)),
          Text(_levelContent[lv] ?? '', style: const TextStyle(color: MC.muted)),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, c) {
            final cols = c.maxWidth > 520 ? 3 : 2;
            const gap = 10.0;
            final w = (c.maxWidth - (cols - 1) * gap) / cols;
            return Wrap(spacing: gap, runSpacing: gap, children: [
              for (final u in _unitList(context))
                SizedBox(
                  width: w,
                  child: Material(
                    color: u.$4.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        Navigator.pop(ctx);
                        u.$5();
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(children: [
                          Icon(u.$3, color: u.$4, size: 24),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(u.$1, style: const TextStyle(fontWeight: FontWeight.w800)),
                              Text(u.$2, style: enText(11, color: MC.muted)),
                              if (_weakMap[s.weakestSkill] == u.$2)
                                Tx('ركّز هنا — أضعف مهاراتك', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: MC.coral)),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ),
            ]);
          }),
          if (!current) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: MC.teal, minimumSize: const Size(0, 50)),
              onPressed: () {
                s.saveProfile((s.profile ?? Profile()).copy()..level = lv);
                Navigator.pop(ctx);
                snack(context, 'أصبح مستواك ${levelAr[lv]}');
              },
              icon: const Icon(Icons.flag_rounded),
              label: const Tx('اجعله مستواي الحالي'),
            ),
          ],
        ]),
      ),
    );
  }

  List<(String, String, IconData, Color, VoidCallback)> _unitList(BuildContext context) => _units0(context);

  String filter = 'all';

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final mine = s.profile?.level ?? 'b1';
    final myIdx = levelOrder.indexOf(mine);
    final shown = [
      for (final (k, lv) in levelOrder.indexed)
        if (filter == 'all' || (filter == 'mine' && k == myIdx) || (filter == 'next' && k >= myIdx) || (filter == 'done' && k < myIdx)) (k, lv)
    ];
    final curProgress = (s.doneLessons.length / 24).clamp(0.05, 0.95).toDouble();
    return Container(
      color: const Color(0xFFF7F8FA),
      child: PageBody(padding: const EdgeInsets.fromLTRB(18, 12, 18, 40), children: [
        Row(children: [
          Expanded(child: Tx('المسارات', style: display(24))),
          const Icon(Icons.search_rounded, color: MC.muted),
        ]),
        const Tx('من المبتدئ إلى المتقدم وفق الإطار الأوروبي المرجعي (CEFR)، وكل مستوى بست وحدات مهارية.',
            style: TextStyle(color: MC.muted)),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final f in const [('all', 'كل المستويات', Icons.tune_rounded), ('mine', 'مستواي', Icons.flag_rounded), ('next', 'القادمة', Icons.trending_up_rounded), ('done', 'المكتملة', Icons.check_circle_rounded)])
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  avatar: Icon(f.$3, size: 16, color: filter == f.$1 ? Colors.white : MC.deep),
                  label: Text(f.$2),
                  selected: filter == f.$1,
                  showCheckmark: false,
                  selectedColor: MC.deep,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(color: filter == f.$1 ? Colors.white : MC.ink, fontWeight: FontWeight.w600),
                  side: const BorderSide(color: MC.line),
                  onSelected: (_) => setState(() => filter = f.$1),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 16),
        if (shown.isNotEmpty && shown.any((e) => e.$1 == myIdx)) ...[
          const Row(children: [
            Icon(Icons.star_rounded, color: MC.gold, size: 20),
            SizedBox(width: 6),
            Tx('المفضّل لك', style: TextStyle(fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 10),
        ],
        LayoutBuilder(builder: (context, c) {
          final cols = c.maxWidth >= 980 ? 3 : (c.maxWidth >= 600 ? 2 : 1);
          const gap = 14.0;
          final w = (c.maxWidth - (cols - 1) * gap) / cols;
          return Wrap(spacing: gap, runSpacing: gap, children: [
            for (final (k, lv) in shown)
              SizedBox(
                width: w,
                child: _course(context, s, lv, k, myIdx, k < myIdx ? 1.0 : (k == myIdx ? curProgress : 0.0)),
              ),
          ]);
        }),
      ]),
    );
  }

  Widget _course(BuildContext context, AppState s, String lv, int k, int myIdx, double progress) {
    final current = k == myIdx;
    final passed = k < myIdx;
    final code = (levelAr[lv] ?? lv).split('(').last.replaceAll(')', '');
    const skills = ['Vocabulary', 'Grammar', 'Listening', 'Speaking', 'Reading', 'Writing'];
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _units(context, lv, current, s),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: current ? MC.mint : MC.line, width: current ? 2 : 1),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              height: 120,
              child: Stack(fit: StackFit.expand, children: [
                SectionArt(_imgs[k % _imgs.length]),
                Container(color: Colors.white.withValues(alpha: 0.15)),
                PositionedDirectional(
                  top: 10,
                  start: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: current ? MC.mint : (passed ? MC.deep : Colors.white),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(current ? 'مستواك' : (passed ? 'مكتمل' : 'قادم'),
                        style: TextStyle(color: current || passed ? Colors.white : MC.deep, fontSize: 11, fontWeight: FontWeight.w800)),
                  ),
                ),
                PositionedDirectional(
                  top: 10,
                  end: 10,
                  child: CircleAvatar(
                    radius: 15,
                    backgroundColor: Colors.white,
                    child: Icon(current ? Icons.star_rounded : Icons.star_border_rounded, size: 18, color: MC.gold),
                  ),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: MC.tealSoft, borderRadius: BorderRadius.circular(8)),
                    child: Text(code, style: enText(12, color: MC.teal, weight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 8),
                  const Tx('· 6 وحدات', style: TextStyle(color: MC.muted, fontSize: 12)),
                ]),
                const SizedBox(height: 8),
                Text('${(levelAr[lv] ?? '').split(' (').first} — ${_levelContent[lv] ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                const SizedBox(height: 8),
                Wrap(spacing: 5, runSpacing: 5, children: [
                  for (final sk in skills.take(4))
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(color: MC.mintSoft, borderRadius: BorderRadius.circular(6)),
                      child: Text(sk.toUpperCase(), style: enText(9.5, color: MC.ok, weight: FontWeight.w700)),
                    ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(color: MC.bg, borderRadius: BorderRadius.circular(6)),
                    child: Text('+2', style: enText(9.5, color: MC.muted, weight: FontWeight.w700)),
                  ),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  const Tx('التقدّم', style: TextStyle(color: MC.muted, fontSize: 12)),
                  const Spacer(),
                  Text('${(progress * 100).round()}%', style: const TextStyle(color: MC.muted, fontSize: 12)),
                ]),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: MC.bg,
                    valueColor: const AlwaysStoppedAnimation(MC.violet),
                  ),
                ),
                const SizedBox(height: 12),
                current
                    ? FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0E6E5C), minimumSize: const Size(0, 44)),
                        onPressed: () => _units(context, lv, current, s),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Tx('تابع'),
                      )
                    : OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                        onPressed: () => _units(context, lv, current, s),
                        icon: Icon(passed ? Icons.replay_rounded : Icons.add_rounded),
                        label: Text(passed ? 'راجع' : 'ابدأ المسار'),
                      ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

const _weakMap = {'vocab': 'Vocabulary', 'grammar': 'Grammar', 'listen': 'Listening', 'speak': 'Speaking', 'read': 'Reading', 'write': 'Writing'};
