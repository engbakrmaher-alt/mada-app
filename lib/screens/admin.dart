import 'package:flutter/material.dart';

import '../cloud.dart';
import '../theme.dart';
import '../widgets.dart';

// =====================================================================
// 🛡️ لوحة الإدارة: تظهر للمشرفين فقط (جدول app_admins على الخادم)
// إحصاءات، وبلاغات المجتمع مع إخفاء الرسالة أو إبقائها، وتقارير الأعطال.
// =====================================================================

/// زر «لوحة الإدارة» في الإعدادات: لا يظهر إلا للمشرف
class AdminEntry extends StatelessWidget {
  const AdminEntry({super.key});
  @override
  Widget build(BuildContext context) {
    if (!Cloud.signedIn) return const SizedBox.shrink();
    return FutureBuilder(
      future: Cloud.db.rpc('am_i_admin'),
      builder: (context, snap) {
        if (snap.data != true) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: GradientButton(
            label: 'لوحة الإدارة',
            icon: Icons.admin_panel_settings_rounded,
            onPressed: () => openPage(context, 'لوحة الإدارة', const AdminScreen()),
          ),
        );
      },
    );
  }
}

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  late Future<(Map, List, List)> data = _load();

  Future<(Map, List, List)> _load() async {
    final stats = await Cloud.db.rpc('admin_stats');
    final reports = await Cloud.db.rpc('admin_reports');
    final crashes = await Cloud.db.from('crash_reports').select().order('created_at', ascending: false).limit(40);
    return (Map<String, dynamic>.from(stats as Map), reports as List, crashes as List);
  }

  void _reload() => setState(() => data = _load());

  Widget _stat(String label, Object? v, IconData icon, Color c) => Container(
        width: 150,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: c.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(20)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: c),
          Text('${v ?? 0}', style: display(26, color: MC.ink)),
          Tx(label, style: const TextStyle(color: MC.muted, fontSize: 12.5)),
        ]),
      );

  Future<void> _resolve(Object id, bool hide) async {
    try {
      await Cloud.db.rpc('admin_resolve', params: {'p_report': id, 'p_hide': hide});
      if (mounted) snack(context, hide ? 'أُخفيت الرسالة وأُغلق البلاغ' : 'أُغلق البلاغ وبقيت الرسالة');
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
          final (st, reports, crashes) = snap.data!;
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: PageBody(children: [
              Wrap(spacing: 10, runSpacing: 10, children: [
                _stat('مستخدمًا', st['users'], Icons.people_rounded, MC.violet),
                _stat('نشطًا هذا الأسبوع', st['active_week'], Icons.bolt_rounded, MC.teal),
                _stat('مجموعة', st['groups'], Icons.groups_rounded, MC.sky),
                _stat('رسالة هذا الأسبوع', st['messages_week'], Icons.chat_rounded, MC.coral),
                _stat('بلاغًا مفتوحًا', st['reports_open'], Icons.flag_rounded, const Color(0xFFE5484D)),
                _stat('عطلًا هذا الأسبوع', st['crashes_week'], Icons.bug_report_rounded, MC.goldDeep),
              ]),
              const SizedBox(height: 18),
              const SectionTitle('بلاغات المجتمع'),
              if (reports.isEmpty) const Panel(child: Muted('لا بلاغات. المجتمع هادئ 👌')),
              for (final r in reports)
                Panel(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Pill(r['status'] == 'open' ? tr('مفتوح') : tr('مغلق'),
                          bg: r['status'] == 'open' ? MC.coralSoft : MC.line, fg: r['status'] == 'open' ? MC.coral : MC.muted),
                      const SizedBox(width: 8),
                      Expanded(child: Text('${r['reported_name'] ?? '—'} ← ${r['reporter_name'] ?? '—'}', style: const TextStyle(fontWeight: FontWeight.w700))),
                      Text('${r['created_at']}'.split('T').first, style: enText(12, color: MC.muted)),
                    ]),
                    const SizedBox(height: 6),
                    if ('${r['reason'] ?? ''}'.isNotEmpty) Text('${tr('السبب')}: ${r['reason']}'),
                    if (r['body'] != null)
                      Container(
                        margin: const EdgeInsets.only(top: 6),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: MC.bg, borderRadius: BorderRadius.circular(12)),
                        child: Text('${r['hidden'] == true ? '🙈 ' : ''}${r['body']}'),
                      ),
                    if (r['status'] == 'open')
                      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                        TextButton(onPressed: () => _resolve(r['id'], false), child: const Tx('أبقِ الرسالة')),
                        FilledButton(onPressed: () => _resolve(r['id'], true), child: const Tx('أخفِ الرسالة')),
                      ]),
                  ]),
                ),
              const SizedBox(height: 18),
              const SectionTitle('تقارير الأعطال'),
              if (crashes.isEmpty) const Panel(child: Muted('لا أعطال مسجّلة ✓')),
              for (final c in crashes)
                Panel(
                  padding: const EdgeInsets.all(12),
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text('${c['error']}', maxLines: 2, overflow: TextOverflow.ellipsis, textDirection: TextDirection.ltr, style: enText(13, weight: FontWeight.w700)),
                    subtitle: Text('${c['app_version']} · ${c['platform']} · ${'${c['created_at']}'.split('.').first.replaceFirst('T', ' ')}',
                        textDirection: TextDirection.ltr, style: enText(11.5, color: MC.muted)),
                    children: [
                      SelectableText('${c['stack']}', textDirection: TextDirection.ltr, style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
                    ],
                  ),
                ),
            ]),
          );
        },
      );
}
