import 'package:flutter/material.dart';

import '../cloud.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

// =====================================================================
// ⚔️ تحديات الأصدقاء و🏆 الدوري الأسبوعي
// =====================================================================

const _kindAr = {'words': 'كلمة جديدة', 'xp': 'نقطة', 'minutes': 'دقيقة تعلّم'};
const _kindIcon = {'words': Icons.style_rounded, 'xp': Icons.star_rounded, 'minutes': Icons.timer_rounded};

class ChallengesTab extends StatefulWidget {
  const ChallengesTab({super.key});
  @override
  State<ChallengesTab> createState() => _ChallengesTabState();
}

class _ChallengesTabState extends State<ChallengesTab> {
  late Future<List<Map<String, dynamic>>> data = _load();

  Future<List<Map<String, dynamic>>> _load() async {
    await Cloud.pushChallenges(AppScope.read(context));
    return Cloud.challenges();
  }

  void _reload() => setState(() => data = _load());

  Future<void> _new() async {
    List friends;
    try {
      friends = (await Cloud.db.rpc('leaderboard', params: {'p_week': weekKey()}) as List).where((r) => r['me'] != true).toList();
    } catch (e) {
      if (mounted) snack(context, Cloud.err(e));
      return;
    }
    if (!mounted) return;
    if (friends.isEmpty) {
      snack(context, 'أضف صديقًا أولًا من «الأصدقاء والمسابقة».');
      return;
    }
    String friend = '${friends.first['user_id']}', kind = 'words';
    int target = 30, days = 7;
    const targets = {'words': [20, 30, 50, 100], 'xp': [100, 200, 300, 500], 'minutes': [60, 120, 180, 300]};
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Tx('تحدٍّ جديد'),
          content: SizedBox(
            width: 400,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Tx('من تتحدّى؟', style: TextStyle(fontWeight: FontWeight.w800)),
              DropdownButton<String>(
                isExpanded: true,
                value: friend,
                items: [for (final f in friends) DropdownMenuItem(value: '${f['user_id']}', child: Text('${f['avatar'] ?? '🙂'} ${f['display_name']}'))],
                onChanged: (v) => set(() => friend = v!),
              ),
              const SizedBox(height: 10),
              const Tx('نوع التحدي', style: TextStyle(fontWeight: FontWeight.w800)),
              Wrap(spacing: 6, children: [
                for (final k in _kindAr.keys)
                  ChoiceChip(
                    label: Tx(k == 'words' ? 'الكلمات' : k == 'xp' ? 'النقاط' : 'الدقائق'),
                    selected: kind == k,
                    onSelected: (_) => set(() {
                      kind = k;
                      target = targets[k]![1];
                    }),
                  ),
              ]),
              const SizedBox(height: 10),
              const Tx('الهدف', style: TextStyle(fontWeight: FontWeight.w800)),
              Wrap(spacing: 6, children: [
                for (final v in targets[kind]!) ChoiceChip(label: Text('$v ${tr(_kindAr[kind]!)}'), selected: target == v, onSelected: (_) => set(() => target = v)),
              ]),
              const SizedBox(height: 10),
              const Tx('المدة', style: TextStyle(fontWeight: FontWeight.w800)),
              Wrap(spacing: 6, children: [
                for (final d in const [3, 7, 14]) ChoiceChip(label: Tx('$d أيام'), selected: days == d, onSelected: (_) => set(() => days = d)),
              ]),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Tx('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Tx('أرسل التحدي')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      await Cloud.createChallenge(friend, kind, target, days);
      if (mounted) snack(context, 'أُرسل التحدي ✓');
      _reload();
    } catch (e) {
      if (mounted) snack(context, Cloud.err(e));
    }
  }

  Widget _bar(String name, int v, int target, Color c) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          SizedBox(width: 90, child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(value: (v / target).clamp(0, 1).toDouble(), minHeight: 12, backgroundColor: MC.line, color: c),
            ),
          ),
          SizedBox(width: 70, child: Text('$v/$target', textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w800))),
        ]),
      );

  Widget _card(Map<String, dynamic> ch) {
    final mine = '${ch['creator']}' == Cloud.uid;
    final other = Cloud.person(mine ? '${ch['opponent']}' : '${ch['creator']}');
    final otherName = '${other?['display_name'] ?? '…'}';
    final kind = '${ch['kind']}', target = (ch['target'] as num).toInt();
    final my = ((mine ? ch['creator_progress'] : ch['opponent_progress']) as num).toInt();
    final his = ((mine ? ch['opponent_progress'] : ch['creator_progress']) as num).toInt();
    final status = '${ch['status']}';
    final ends = DateTime.tryParse('${ch['ends_at']}')?.toLocal();
    final over = status == 'done' || (ends != null && DateTime.now().isAfter(ends));
    final left = ends == null ? null : ends.difference(DateTime.now()).inHours;
    String verdict() {
      final a = my >= target, b = his >= target;
      if (a && !b) return '🏆 فزت!';
      if (b && !a) return 'فاز $otherName هذه المرة';
      if (my > his) return '🏆 فزت بالتقدّم!';
      if (his > my) return 'فاز $otherName بالتقدّم';
      return 'تعادل!';
    }

    return Panel(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(_kindIcon[kind], color: MC.coral),
          const SizedBox(width: 8),
          Expanded(child: Tx('$target ${_kindAr[kind]} · ${ch['days']} أيام', style: display(16))),
          Text(mine ? 'ضد $otherName' : 'من $otherName', style: const TextStyle(color: MC.muted)),
        ]),
        const SizedBox(height: 8),
        if (status == 'pending' && !mine)
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton(onPressed: () => _respond('${ch['id']}', false), child: const Tx('رفض')),
            FilledButton(onPressed: () => _respond('${ch['id']}', true), child: const Tx('اقبل التحدي')),
          ])
        else if (status == 'pending')
          Row(children: [
            const Expanded(child: Tx('بانتظار قبول صديقك…', style: TextStyle(color: MC.muted))),
            TextButton(
              onPressed: () async {
                await Cloud.cancelChallenge('${ch['id']}');
                _reload();
              },
              child: const Tx('إلغاء'),
            ),
          ])
        else if (status == 'declined')
          const Tx('رُفض التحدي.', style: TextStyle(color: MC.muted))
        else ...[
          _bar(tr('أنت'), my, target, MC.coral),
          _bar(otherName, his, target, MC.violet),
          const SizedBox(height: 4),
          over
              ? Tx(verdict(), style: display(16, color: MC.goldDeep))
              : Tx(left != null && left < 48 ? 'باقي $left ساعة' : 'باقي ${(left ?? 0) ~/ 24} أيام', style: const TextStyle(color: MC.muted)),
        ],
      ]),
    );
  }

  Future<void> _respond(String id, bool accept) async {
    try {
      await Cloud.respondChallenge(id, accept);
      _reload();
    } catch (e) {
      if (mounted) snack(context, Cloud.err(e));
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: data,
        builder: (context, snap) {
          if (snap.hasError) return PageBody(children: [ErrorText(Cloud.err(snap.error!))]);
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final list = snap.data!;
          final active = list.where((c) => c['status'] != 'declined').toList();
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: PageBody(children: [
              GradientButton(label: 'تحدٍّ جديد لصديق', icon: Icons.sports_kabaddi_rounded, onPressed: _new),
              const SizedBox(height: 14),
              if (active.isEmpty) const Panel(child: Muted('لا تحديات بعد. تحدَّ صديقًا: من يحفظ كلمات أكثر هذا الأسبوع؟')),
              for (final c in active) Padding(padding: const EdgeInsets.only(bottom: 10), child: _card(c)),
            ]),
          );
        },
      );
}

class LeagueTab extends StatefulWidget {
  const LeagueTab({super.key});
  @override
  State<LeagueTab> createState() => _LeagueTabState();
}

class _LeagueTabState extends State<LeagueTab> {
  late Future<(List<Map<String, dynamic>>, Map?)> data = _load();

  Future<(List<Map<String, dynamic>>, Map?)> _load() async {
    await Cloud.pushSummary(AppScope.read(context));
    return (await Cloud.league(), await Cloud.myProfile());
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: data,
        builder: (context, snap) {
          if (snap.hasError) return PageBody(children: [ErrorText(Cloud.err(snap.error!))]);
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final (rows, me) = snap.data!;
          final inLeague = me?['in_league'] != false;
          final level = '${me?['level'] ?? ''}'.toUpperCase();
          return RefreshIndicator(
            onRefresh: () async => setState(() => data = _load()),
            child: PageBody(children: [
              Panel(
                gradient: const LinearGradient(colors: [Color(0xFFFFE7B8), Color(0xFFFFD6E8)]),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Tx('دوري المستوى $level', style: display(20)),
                  const Tx('تنافس هذا الأسبوع مع متعلّمين بمستواك نفسه. الثلاثة الأوائل يحصلون على شارة الأسبوع، ويبدأ الدوري من جديد كل اثنين.',
                      style: TextStyle(height: 1.5)),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: inLeague,
                    title: const Tx('أشارك في الدوري'),
                    onChanged: (v) async {
                      try {
                        await Cloud.setInLeague(v);
                        setState(() => data = _load());
                      } catch (e) {
                        if (context.mounted) snack(context, Cloud.err(e));
                      }
                    },
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              if (!inLeague)
                const Panel(child: Muted('لست في الدوري الآن. فعّل المشاركة لتظهر في الترتيب.'))
              else if (rows.isEmpty)
                const Panel(child: Muted('اجمع نقاطًا هذا الأسبوع لتظهر في الدوري.'))
              else
                Panel(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(children: [
                    for (final (i, r) in rows.indexed) ...[
                      if (i > 0 && (r['rank'] as num) - (rows[i - 1]['rank'] as num) > 1)
                        const Padding(padding: EdgeInsets.all(4), child: Text('⋯', style: TextStyle(color: MC.muted, fontSize: 18))),
                      Container(
                        color: r['me'] == true ? MC.coralSoft : null,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        child: Row(children: [
                          SizedBox(
                            width: 38,
                            child: Text((r['rank'] as num) <= 3 ? const ['🥇', '🥈', '🥉'][(r['rank'] as num).toInt() - 1] : '${r['rank']}',
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          ),
                          Text('${r['avatar'] ?? '🙂'}', style: const TextStyle(fontSize: 20)),
                          const SizedBox(width: 8),
                          Expanded(child: Text('${r['display_name']}${r['me'] == true ? tr(' (أنت)') : ''}', style: const TextStyle(fontWeight: FontWeight.w700))),
                          Text('${r['xp']}', style: enText(16, weight: FontWeight.w800, color: MC.goldDeep)),
                          const Icon(Icons.star_rounded, color: MC.goldDeep, size: 18),
                        ]),
                      ),
                    ],
                  ]),
                ),
            ]),
          );
        },
      );
}
