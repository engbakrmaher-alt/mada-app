import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ai.dart';
import '../cloud.dart';
import '../placement_data.dart';
import '../prompts.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'community_plus.dart';
import 'teacher_tools.dart';

// =====================================================================
// 🌐 مجتمع مدى (يحتاج حسابًا):
//   • غرف محادثة حسب المستوى وغرف نقاش بقواعد وإشراف (7.1، 7.3)
//   • شريك تعلّم مع الإبلاغ والحظر (7.2)
//   • الأصدقاء ومسابقة الأسبوع (6.5)
//   • المجموعات: فصل للمعلّم، عائلة لوليّ الأمر، مجموعة دراسة؛
//     بلوحة متابعة (10.7) وأنشطة جماعية (7.8)
// =====================================================================

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});
  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  StreamSubscription? _auth;

  @override
  void initState() {
    super.initState();
    if (Cloud.ready) _auth = Cloud.db.auth.onAuthStateChange.listen((_) => mounted ? setState(() {}) : null);
  }

  @override
  void dispose() {
    _auth?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!Cloud.ready) {
      return const PageBody(children: [Panel(child: Muted('تعذّر الاتصال بالخادم الآن. تأكد من الإنترنت ثم أعد فتح التطبيق.'))]);
    }
    if (!Cloud.signedIn) return const AuthPanel();
    final kid = AppScope.of(context).isKid;
    final tabs = kid
        ? [Tab(text: tr('مجموعاتي'))]
        : [Tab(text: tr('الغرف')), Tab(text: tr('شريك التعلّم')), Tab(text: tr('الأصدقاء والمسابقة')), Tab(text: tr('التحديات')), Tab(text: tr('الدوري')), Tab(text: tr('المجموعات'))];
    final views = kid ? const [_Groups()] : const [_Rooms(), _Partner(), _Friends(), ChallengesTab(), LeagueTab(), _Groups()];
    return DefaultTabController(
      length: tabs.length,
      child: Column(children: [
        Material(
          color: Colors.white,
          child: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: MC.coral,
            indicatorColor: MC.coral,
            unselectedLabelColor: MC.muted,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800),
            tabs: tabs,
          ),
        ),
        Expanded(child: TabBarView(children: views)),
      ]),
    );
  }
}

// ------------------------------------------------------------ الدخول وإنشاء الحساب
class AuthPanel extends StatefulWidget {
  const AuthPanel({super.key});
  @override
  State<AuthPanel> createState() => _AuthPanelState();
}

class _AuthPanelState extends State<AuthPanel> {
  final email = TextEditingController();
  final pass = TextEditingController();
  late final name = TextEditingController(text: AppScope.read(context).profile?.name ?? '');
  bool newAcc = true, busy = false;
  String err = '';

  @override
  void dispose() {
    for (final c in [email, pass, name]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> go() async {
    final s = AppScope.read(context);
    if (!email.text.contains('@') || pass.text.length < 6) {
      setState(() => err = 'اكتب بريدًا صحيحًا، وكلمة مرور من ٦ أحرف على الأقل.');
      return;
    }
    setState(() {
      busy = true;
      err = '';
    });
    try {
      if (newAcc) {
        await Cloud.signUp(email.text, pass.text, name.text, s);
        if (!Cloud.signedIn) {
          setState(() => err = 'أُنشئ الحساب. افتح رسالة التفعيل في بريدك، ثم ارجع وسجّل الدخول.');
          newAcc = false;
        }
      } else {
        await Cloud.signIn(email.text, pass.text, s);
      }
      if (Cloud.signedIn && mounted) snack(context, 'أهلًا بك في مجتمع مدى ✓');
    } catch (e) {
      setState(() => err = Cloud.err(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        Panel(
          gradient: MG.candy,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Tx('حسابك في مدى', style: display(22, weight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Tx('حساب واحد يحفظ تقدّمك على الخادم، فتتابع من ويندوز أو أندرويد، ويفتح لك الغرف والأصدقاء والمجموعات.',
                style: TextStyle(color: MC.body, height: 1.6, fontSize: 13.5)),
          ]),
        ),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SegmentedButton<bool>(
              segments: const [ButtonSegment(value: true, label: Tx('حساب جديد')), ButtonSegment(value: false, label: Tx('لديّ حساب'))],
              selected: {newAcc},
              onSelectionChanged: (v) => setState(() => newAcc = v.first),
            ),
            const SizedBox(height: 12),
            if (newAcc) ...[
              TextField(controller: name, decoration: InputDecoration(labelText: tr('الاسم الظاهر للآخرين'))),
              const SizedBox(height: 10),
            ],
            Directionality(
              textDirection: TextDirection.ltr,
              child: TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: 'Email')),
            ),
            const SizedBox(height: 10),
            Directionality(
              textDirection: TextDirection.ltr,
              child: TextField(controller: pass, obscureText: true, decoration: InputDecoration(labelText: 'Password'), onSubmitted: (_) => go()),
            ),
            const SizedBox(height: 12),
            GradientButton(label: newAcc ? 'أنشئ الحساب' : 'دخول', icon: Icons.login_rounded, busy: busy, onPressed: go),
            ErrorText(err),
          ]),
        ),
        const Panel(
          color: MC.tealSoft,
          child: Tx('🔒 بريدك لا يظهر لأحد. الآخرون يرون اسمك ومستواك فقط. مفاتيح الذكاء الاصطناعي لا تُرفع إلى الخادم أبدًا.',
              style: TextStyle(height: 1.6)),
        ),
      ]);
}

/// بطاقة الحساب والمزامنة (في الإعدادات وفي حسابي)
class SyncCard extends StatefulWidget {
  const SyncCard({super.key});
  @override
  State<SyncCard> createState() => _SyncCardState();
}

class _SyncCardState extends State<SyncCard> {
  bool busy = false;
  String last = '', msg = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = await Cloud.lastSync(AppScope.read(context));
    if (mounted) setState(() => last = l);
  }

  Future<void> sync() async {
    final s = AppScope.read(context);
    setState(() => busy = true);
    final r = await Cloud.sync(s);
    await _load();
    if (mounted) {
      setState(() {
        busy = false;
        msg = r ?? 'كل شيء متزامن ✓';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!Cloud.ready) return const SizedBox.shrink();
    if (!Cloud.signedIn) {
      return Panel(
        child: Row(children: [
          const Icon(Icons.cloud_off_rounded, color: MC.muted),
          const SizedBox(width: 10),
          const Expanded(child: Tx('لم تسجّل الدخول. أنشئ حسابًا لتحفظ تقدّمك وتنقله بين أجهزتك.')),
          FilledButton(onPressed: () => openPage(context, 'مجتمع مدى', const CommunityScreen()), child: const Tx('حسابي')),
        ]),
      );
    }
    final t = DateTime.tryParse(last)?.toLocal();
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(Icons.cloud_done_rounded, color: MC.teal),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(Cloud.user?.email ?? '', textDirection: TextDirection.ltr, style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(t == null ? 'لم تتم المزامنة بعد' : 'آخر مزامنة: ${dayKey(t)} ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
                  style: const TextStyle(color: MC.muted, fontSize: 12.5)),
            ]),
          ),
          FilledButton.tonalIcon(
            onPressed: busy ? null : sync,
            icon: busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.sync_rounded),
            label: const Tx('زامن الآن'),
          ),
        ]),
        if (msg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Muted(msg, size: 12.5)),
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Muted('تعمل دون إنترنت كالمعتاد، وتُرفع تغييراتك تلقائيًا كل بضع دقائق عند توفّر الاتصال.', size: 12),
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(
            onPressed: () async {
              await Cloud.signOut();
              if (mounted) setState(() {});
            },
            child: const Tx('تسجيل الخروج'),
          ),
        ),
      ]),
    );
  }
}

// ------------------------------------------------------------ الغرف
class _Rooms extends StatefulWidget {
  const _Rooms();
  @override
  State<_Rooms> createState() => _RoomsState();
}

class _RoomsState extends State<_Rooms> {
  late Future<List<Map<String, dynamic>>> rooms = _load();

  Future<List<Map<String, dynamic>>> _load() async =>
      await Cloud.db.from('rooms').select().inFilter('kind', ['level', 'discussion']).order('kind').order('name');

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: rooms,
        builder: (context, snap) {
          if (snap.hasError) return PageBody(children: [ErrorText(Cloud.err(snap.error!))]);
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final list = snap.data!;
          final my = AppScope.of(context).profile?.level ?? 'b1';
          return RefreshIndicator(
            onRefresh: () async => setState(() => rooms = _load()),
            child: PageBody(children: [
              const Panel(
                color: MC.goldPale,
                child: Tx('قواعد المجتمع: الإنجليزية فقط، والاحترام دائمًا. لا روابط ولا أرقام هواتف ولا بيانات شخصية. اضغط مطوّلًا على أي رسالة للإبلاغ أو الحظر.',
                    style: TextStyle(height: 1.6, fontWeight: FontWeight.w600)),
              ),
              const SectionTitle('غرف حسب المستوى'),
              for (final r in list.where((r) => r['kind'] == 'level')) _tile(r, highlight: '${r['level']}' == my || (my.startsWith('a') && '${r['level']}' == 'a2')),
              const SectionTitle('غرف نقاش بإشراف'),
              for (final r in list.where((r) => r['kind'] == 'discussion')) _tile(r),
            ]),
          );
        },
      );

  Widget _tile(Map r, {bool highlight = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => openPage(context, '${r['name']}', RoomChat(room: Map<String, dynamic>.from(r))),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: highlight ? Border.all(color: MC.coral, width: 1.5) : null),
              child: Row(children: [
                CircleAvatar(
                  backgroundColor: (r['kind'] == 'level' ? MC.teal : MC.violet).withValues(alpha: 0.15),
                  child: Icon(r['kind'] == 'level' ? Icons.forum_rounded : Icons.record_voice_over_rounded, color: r['kind'] == 'level' ? MC.teal : MC.violet),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${r['name']}', textDirection: TextDirection.ltr, style: enText(16, weight: FontWeight.w800)),
                    Text('${r['topic']}', textDirection: TextDirection.ltr, style: enText(12.5, color: MC.muted)),
                  ]),
                ),
                if (highlight) const Pill('مستواك', bg: MC.coralSoft, fg: MC.coral),
              ]),
            ),
          ),
        ),
      );
}

/// غرفة محادثة مباشرة
class RoomChat extends StatefulWidget {
  final Map<String, dynamic> room;
  const RoomChat({super.key, required this.room});
  @override
  State<RoomChat> createState() => _RoomChatState();
}

class _RoomChatState extends State<RoomChat> {
  final c = TextEditingController();
  final scroll = ScrollController();
  late final Stream<List<Map<String, dynamic>>> stream =
      Cloud.db.from('messages').stream(primaryKey: ['id']).eq('room_id', widget.room['id']).order('created_at', ascending: false).limit(150);
  bool sending = false, moderator = false;

  @override
  void initState() {
    super.initState();
    _checkMod();
  }

  Future<void> _checkMod() async {
    final g = widget.room['group_id'];
    try {
      final admin = await Cloud.db.from('app_admins').select('user_id').eq('user_id', Cloud.uid).maybeSingle();
      var owner = false;
      if (g != null) {
        final row = await Cloud.db.from('groups').select('owner').eq('id', g).maybeSingle();
        owner = row?['owner'] == Cloud.uid;
      }
      if (mounted) setState(() => moderator = admin != null || owner);
    } catch (_) {}
  }

  @override
  void dispose() {
    c.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final t = c.text.trim();
    if (t.isEmpty) return;
    setState(() => sending = true);
    try {
      await Cloud.db.from('messages').insert({'room_id': widget.room['id'], 'user_id': Cloud.uid, 'body': t});
      c.clear();
      AppScope.read(context).track('speak');
    } catch (e) {
      if (mounted) snack(context, Cloud.err(e));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _actions(Map m) async {
    final mine = m['user_id'] == Cloud.uid;
    final who = Cloud.person('${m['user_id']}');
    final a = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.copy_rounded), title: const Tx('نسخ'), onTap: () => Navigator.pop(ctx, 'copy')),
          if (mine || moderator) ListTile(leading: const Icon(Icons.delete_outline_rounded), title: const Tx('حذف الرسالة'), onTap: () => Navigator.pop(ctx, 'delete')),
          if (!mine && moderator) ListTile(leading: const Icon(Icons.visibility_off_rounded), title: const Tx('إخفاء (إشراف)'), onTap: () => Navigator.pop(ctx, 'hide')),
          if (!mine) ...[
            ListTile(leading: const Icon(Icons.flag_rounded, color: MC.coral), title: const Tx('إبلاغ عن الرسالة'), onTap: () => Navigator.pop(ctx, 'report')),
            ListTile(
              leading: const Icon(Icons.block_rounded, color: MC.bad),
              title: Text('حظر ${who?['display_name'] ?? 'هذا المستخدم'}'),
              subtitle: const Tx('لن ترى رسائله، ولن يستطيع طلب الشراكة معك'),
              onTap: () => Navigator.pop(ctx, 'block'),
            ),
          ],
        ]),
      ),
    );
    if (!mounted || a == null) return;
    try {
      switch (a) {
        case 'copy':
          await Clipboard.setData(ClipboardData(text: '${m['body']}'));
          if (mounted) snack(context, 'تم النسخ ✓');
        case 'delete':
          await Cloud.db.from('messages').delete().eq('id', m['id']);
        case 'hide':
          await Cloud.db.from('messages').update({'hidden': true}).eq('id', m['id']);
        case 'report':
          final reason = await _ask('سبب البلاغ', 'إساءة، كلام غير لائق، إزعاج، طلب بيانات شخصية…');
          if (reason == null) return;
          await Cloud.db.from('reports').insert({'reporter': Cloud.uid, 'message_id': m['id'], 'reason': reason});
          if (mounted) snack(context, 'وصل بلاغك. شكرًا لأنك تحمي المجتمع 🙏');
        case 'block':
          await Cloud.db.from('blocks').insert({'blocker': Cloud.uid, 'blocked': m['user_id']});
          if (mounted) snack(context, 'تم الحظر. لن تظهر لك رسائله.');
      }
    } catch (e) {
      if (mounted) snack(context, Cloud.err(e));
    }
  }

  Future<String?> _ask(String title, String hint) async {
    final t = TextEditingController();
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: t, autofocus: true, maxLength: 300, decoration: InputDecoration(hintText: hint)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Tx('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, t.text.trim()), child: const Tx('إرسال')),
        ],
      ),
    );
    t.dispose();
    return r;
  }

  @override
  Widget build(BuildContext context) {
    final rules = '${widget.room['rules'] ?? ''}';
    return Column(children: [
      if (rules.isNotEmpty)
        Container(
          width: double.infinity,
          color: MC.goldPale,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(rules, style: const TextStyle(fontSize: 12.5, height: 1.5)),
        ),
      Expanded(
        child: StreamBuilder<List<Map<String, dynamic>>>(
          stream: stream,
          builder: (context, snap) {
            if (snap.hasError) return Center(child: Padding(padding: const EdgeInsets.all(20), child: ErrorText(Cloud.err(snap.error!))));
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final msgs = snap.data!.where((m) => m['hidden'] != true || moderator).toList();
            return FutureBuilder(
              future: Cloud.people(msgs.map((m) => '${m['user_id']}')),
              builder: (context, _) {
                if (msgs.isEmpty) return const Center(child: Muted('لا رسائل بعد. ابدأ أنت: Hi everyone! 👋'));
                return ListView.builder(
                  controller: scroll,
                  reverse: true,
                  padding: const EdgeInsets.all(14),
                  itemCount: msgs.length,
                  itemBuilder: (context, i) => _bubble(msgs[i]),
                );
              },
            );
          },
        ),
      ),
      SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
          color: Colors.white,
          child: Row(children: [
            Expanded(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: TextField(
                  controller: c,
                  maxLength: 600,
                  minLines: 1,
                  maxLines: 4,
                  onSubmitted: (_) => send(),
                  decoration: InputDecoration(hintText: 'Write in English…', counterText: ''),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: tr('إرسال'),
              onPressed: sending ? null : send,
              icon: sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send_rounded),
            ),
          ]),
        ),
      ),
    ]);
  }

  Widget _bubble(Map m) {
    final mine = m['user_id'] == Cloud.uid;
    final p = Cloud.person('${m['user_id']}');
    final t = DateTime.tryParse('${m['created_at']}')?.toLocal();
    return Align(
      alignment: mine ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
      child: GestureDetector(
        onLongPress: () => _actions(m),
        onSecondaryTap: () => _actions(m),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 520),
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          decoration: BoxDecoration(
            color: m['hidden'] == true ? MC.line : (mine ? MC.tealSoft : Colors.white),
            borderRadius: BorderRadius.circular(16),
            boxShadow: MS.soft,
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (!mine)
              Text('${p?['avatar'] ?? '🙂'} ${p?['display_name'] ?? '…'} · ${(levelAr['${p?['level']}'] ?? '').split(' ').first}',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: MC.violet)),
            Text('${m['body']}', textDirection: TextDirection.ltr, style: enText(15, height: 1.4)),
            Text(
              '${m['hidden'] == true ? 'مخفية · ' : ''}${t == null ? '' : '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}'}',
              style: const TextStyle(fontSize: 10.5, color: MC.muted),
            ),
          ]),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------ شريك التعلّم
class _Partner extends StatefulWidget {
  const _Partner();
  @override
  State<_Partner> createState() => _PartnerState();
}

class _PartnerState extends State<_Partner> {
  late Future<_PData> data = _load();
  final note = TextEditingController();

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<_PData> _load() async {
    final me = await Cloud.myProfile();
    note.text = '${me?['partner_note'] ?? ''}';
    final reqs = await Cloud.db.from('partner_requests').select().or('from_user.eq.${Cloud.uid},to_user.eq.${Cloud.uid}').order('created_at', ascending: false);
    final blocked = await Cloud.db.from('blocks').select('blocked').eq('blocker', Cloud.uid);
    final hidden = {for (final b in blocked) '${b['blocked']}', for (final r in reqs) '${r['from_user']}', for (final r in reqs) '${r['to_user']}'};
    final seekers = await Cloud.db
        .from('profiles')
        .select('id, display_name, avatar, level, partner_note')
        .eq('seeking_partner', true)
        .eq('is_kid', false)
        .neq('id', Cloud.uid)
        .order('last_seen', ascending: false)
        .limit(40);
    await Cloud.people([for (final r in reqs) '${r['from_user']}', for (final r in reqs) '${r['to_user']}']);
    return _PData(me ?? {}, reqs, seekers.where((p) => !hidden.contains('${p['id']}')).toList());
  }

  void _reload() => setState(() => data = _load());

  Future<void> _seek(bool v) async {
    try {
      await Cloud.db.from('profiles').update({'seeking_partner': v, 'partner_note': note.text.trim()}).eq('id', Cloud.uid);
      _reload();
    } catch (e) {
      if (mounted) snack(context, Cloud.err(e));
    }
  }

  Future<void> _request(String to) async {
    try {
      await Cloud.db.from('partner_requests').insert({'from_user': Cloud.uid, 'to_user': to});
      if (mounted) snack(context, 'أُرسل طلب الشراكة ✓');
      _reload();
    } catch (e) {
      if (mounted) snack(context, Cloud.err(e));
    }
  }

  Future<void> _accept(Map r) async {
    try {
      final rid = await Cloud.db.rpc('accept_partner', params: {'p_request': r['id']});
      _reload();
      if (mounted) _open('$rid');
    } catch (e) {
      if (mounted) snack(context, Cloud.err(e));
    }
  }

  Future<void> _open(String roomId) async {
    final room = await Cloud.db.from('rooms').select().eq('id', roomId).maybeSingle();
    if (room != null && mounted) openPage(context, 'شريك التعلّم', RoomChat(room: room));
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_PData>(
        future: data,
        builder: (context, snap) {
          if (snap.hasError) return PageBody(children: [ErrorText(Cloud.err(snap.error!))]);
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final d = snap.data!;
          final seeking = d.me['seeking_partner'] == true;
          final incoming = d.reqs.where((r) => r['to_user'] == Cloud.uid && r['status'] == 'pending').toList();
          final partners = d.reqs.where((r) => r['status'] == 'accepted').toList();
          final sent = d.reqs.where((r) => r['from_user'] == Cloud.uid && r['status'] == 'pending').toList();
          String other(Map r) => r['from_user'] == Cloud.uid ? '${r['to_user']}' : '${r['from_user']}';
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: PageBody(children: [
              Panel(
                gradient: MG.candy,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Tx('شريك تعلّم', style: display(20, weight: FontWeight.w800)),
                  const Tx('تدرّب على المحادثة مع متعلّم آخر بمستواك. لا يظهر بريدك، وتستطيع الإبلاغ أو الحظر في أي لحظة.',
                      style: TextStyle(color: MC.body, height: 1.6, fontSize: 13)),
                  const SizedBox(height: 10),
                  TextField(controller: note, maxLength: 160, decoration: InputDecoration(hintText: tr('عرّف بنفسك باختصار: اهتماماتك وما تريد التدرّب عليه'), counterText: '')),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: seeking,
                    onChanged: _seek,
                    title: const Tx('أبحث عن شريك الآن'),
                    subtitle: const Tx('يظهر اسمك ومستواك ونبذتك لمن يبحث', style: TextStyle(fontSize: 12)),
                  ),
                ]),
              ),
              if (incoming.isNotEmpty) ...[
                const SectionTitle('طلبات وصلتك'),
                for (final r in incoming)
                  _person(Cloud.person('${r['from_user']}') ?? {}, trailing: [
                    TextButton(
                      onPressed: () async {
                        await Cloud.db.from('partner_requests').update({'status': 'declined'}).eq('id', r['id']);
                        _reload();
                      },
                      child: const Tx('رفض'),
                    ),
                    FilledButton(onPressed: () => _accept(r), child: const Tx('قبول')),
                  ]),
              ],
              if (partners.isNotEmpty) ...[
                const SectionTitle('شركائي'),
                for (final r in partners)
                  _person(Cloud.person(other(r)) ?? {}, trailing: [
                    FilledButton.icon(onPressed: () => _open('${r['room_id']}'), icon: const Icon(Icons.chat_rounded), label: const Tx('محادثة')),
                  ]),
              ],
              const SectionTitle('يبحثون عن شريك'),
              if (d.seekers.isEmpty) const Panel(child: Muted('لا أحد يبحث الآن. فعّل «أبحث عن شريك» ليجدك الآخرون.')),
              for (final p in d.seekers)
                _person(p, trailing: [
                  if (sent.any((r) => r['to_user'] == p['id']))
                    const Pill('أُرسل', bg: MC.line, fg: MC.muted)
                  else
                    FilledButton.tonal(onPressed: () => _request('${p['id']}'), child: const Tx('اطلب الشراكة')),
                ]),
            ]),
          );
        },
      );

  Widget _person(Map p, {List<Widget> trailing = const []}) => Panel(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          CircleAvatar(backgroundColor: MC.violet.withValues(alpha: 0.12), child: Text('${p['avatar'] ?? '🙂'}', style: const TextStyle(fontSize: 20))),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${p['display_name'] ?? '…'}', style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(levelAr['${p['level']}'] ?? '', style: const TextStyle(color: MC.teal, fontSize: 12)),
              if ('${p['partner_note'] ?? ''}'.isNotEmpty) Text('${p['partner_note']}', style: const TextStyle(color: MC.muted, fontSize: 12.5)),
            ]),
          ),
          ...trailing,
        ]),
      );
}

class _PData {
  final Map me;
  final List reqs;
  final List seekers;
  _PData(this.me, this.reqs, this.seekers);
}

// ------------------------------------------------------------ الأصدقاء ومسابقة الأسبوع
class _Friends extends StatefulWidget {
  const _Friends();
  @override
  State<_Friends> createState() => _FriendsState();
}

class _FriendsState extends State<_Friends> {
  late Future<(Map?, List, List)> data = _load();

  Future<(Map?, List, List)> _load() async {
    await Cloud.pushSummary(AppScope.read(context));
    final me = await Cloud.myProfile();
    final board = await Cloud.db.rpc('leaderboard', params: {'p_week': weekKey()});
    final pending = await Cloud.db.from('friendships').select().eq('addressee', Cloud.uid).eq('status', 'pending');
    await Cloud.people([for (final f in pending) '${f['requester']}']);
    return (me, board as List, pending);
  }

  void _reload() => setState(() => data = _load());

  Future<void> _add() async {
    final c = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Tx('أضف صديقًا'),
        content: TextField(controller: c, autofocus: true, textCapitalization: TextCapitalization.characters, decoration: InputDecoration(hintText: tr('رمز صديقك (٦ أحرف)'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Tx('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Tx('أضف')),
        ],
      ),
    );
    c.dispose();
    if (code == null || code.trim().isEmpty) return;
    try {
      final r = await Cloud.db.rpc('add_friend', params: {'p_code': code});
      if (mounted) snack(context, r == 'accepted' ? 'أصبحتما صديقين ✓' : 'أُرسل الطلب ✓');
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
          final (me, board, pending) = snap.data!;
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: PageBody(children: [
              Panel(
                gradient: MG.candy,
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Tx('رمزك للأصدقاء', style: TextStyle(color: MC.body)),
                      Text('${me?['friend_code'] ?? ''}', style: enText(30, weight: FontWeight.w800, color: MC.plum).copyWith(letterSpacing: 4)),
                    ]),
                  ),
                  IconButton(
                    tooltip: tr('نسخ'),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: '${me?['friend_code'] ?? ''}'));
                      snack(context, 'نُسخ الرمز ✓');
                    },
                    icon: const Icon(Icons.copy_rounded),
                  ),
                  FilledButton.icon(onPressed: _add, icon: const Icon(Icons.person_add_rounded), label: const Tx('أضف صديقًا')),
                ]),
              ),
              if (pending.isNotEmpty) ...[
                const SectionTitle('طلبات صداقة'),
                for (final f in pending)
                  Panel(
                    padding: const EdgeInsets.all(12),
                    child: Row(children: [
                      Expanded(child: Text('${Cloud.person('${f['requester']}')?['display_name'] ?? '…'}', style: const TextStyle(fontWeight: FontWeight.w800))),
                      TextButton(
                        onPressed: () async {
                          await Cloud.db.from('friendships').delete().eq('requester', f['requester']).eq('addressee', Cloud.uid);
                          _reload();
                        },
                        child: const Tx('رفض'),
                      ),
                      FilledButton(
                        onPressed: () async {
                          await Cloud.db.from('friendships').update({'status': 'accepted'}).eq('requester', f['requester']).eq('addressee', Cloud.uid);
                          _reload();
                        },
                        child: const Tx('قبول'),
                      ),
                    ]),
                  ),
              ],
              const SectionTitle('مسابقة الأسبوع بين الأصدقاء'),
              const Muted('الترتيب بنقاط هذا الأسبوع، ويبدأ من جديد كل اثنين.', size: 12.5),
              const SizedBox(height: 8),
              LeaderboardList(rows: board),
            ]),
          );
        },
      );
}

class LeaderboardList extends StatelessWidget {
  final List rows;
  const LeaderboardList({super.key, required this.rows});
  @override
  Widget build(BuildContext context) {
    if (rows.length <= 1) return const Panel(child: Muted('أضف أصدقاء برمزهم لتبدأ المسابقة!'));
    const medals = ['🥇', '🥈', '🥉'];
    return Panel(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(children: [
        for (final (i, r) in rows.indexed)
          Container(
            color: r['me'] == true ? MC.coralSoft : null,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(children: [
              SizedBox(width: 34, child: Text(i < 3 ? medals[i] : '${i + 1}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
              Text('${r['avatar'] ?? '🙂'}', style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Expanded(child: Text('${r['display_name']}${r['me'] == true ? ' (أنت)' : ''}', style: const TextStyle(fontWeight: FontWeight.w700))),
              Text('${r['xp']}', style: enText(16, weight: FontWeight.w800, color: MC.goldDeep)),
              const Icon(Icons.star_rounded, color: MC.goldDeep, size: 18),
            ]),
          ),
      ]),
    );
  }
}

// ------------------------------------------------------------ المجموعات
class _Groups extends StatefulWidget {
  const _Groups();
  @override
  State<_Groups> createState() => _GroupsState();
}

const groupKinds = {'study': 'مجموعة دراسة', 'class': 'فصل (معلّم)', 'family': 'عائلة (وليّ أمر)'};

class _GroupsState extends State<_Groups> {
  late Future<List> data = _load();

  Future<List> _load() async {
    await Cloud.pushSummary(AppScope.read(context));
    return await Cloud.db.from('group_members').select('role, groups(*)').eq('user_id', Cloud.uid);
  }

  void _reload() => setState(() => data = _load());

  Future<void> _create() async {
    final name = TextEditingController();
    var kind = 'study';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Tx('مجموعة جديدة'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextField(controller: name, autofocus: true, decoration: InputDecoration(labelText: tr('اسم المجموعة'))),
            const SizedBox(height: 10),
            for (final k in groupKinds.entries)
              RadioListTile<String>(contentPadding: EdgeInsets.zero, value: k.key, groupValue: kind, onChanged: (v) => set(() => kind = v!), title: Text(k.value)),
            const Muted('مالك المجموعة يرى تقدّم أعضائها، ويشرف على غرفتها وأنشطتها.', size: 12),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Tx('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, name.text.trim().length >= 2), child: const Tx('أنشئ')),
          ],
        ),
      ),
    );
    final n = name.text.trim();
    name.dispose();
    if (ok != true) return;
    try {
      await Cloud.db.from('groups').insert({'name': n, 'kind': kind, 'owner': Cloud.uid});
      _reload();
    } catch (e) {
      if (mounted) snack(context, Cloud.err(e));
    }
  }

  Future<void> _join() async {
    final c = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Tx('انضم إلى مجموعة'),
        content: TextField(controller: c, autofocus: true, textCapitalization: TextCapitalization.characters, decoration: InputDecoration(hintText: tr('رمز المجموعة من المعلّم أو وليّ الأمر'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Tx('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Tx('انضم')),
        ],
      ),
    );
    c.dispose();
    if (code == null || code.trim().isEmpty) return;
    try {
      await Cloud.db.rpc('join_group', params: {'p_code': code});
      if (mounted) snack(context, 'انضممت إلى المجموعة ✓');
      _reload();
    } catch (e) {
      if (mounted) snack(context, Cloud.err(e));
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List>(
        future: data,
        builder: (context, snap) {
          if (snap.hasError) return PageBody(children: [ErrorText(Cloud.err(snap.error!))]);
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final kid = AppScope.of(context).isKid;
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: PageBody(children: [
              Wrap(spacing: 10, runSpacing: 10, children: [
                FilledButton.icon(onPressed: _join, icon: const Icon(Icons.group_add_rounded), label: const Tx('انضم برمز')),
                if (!kid) OutlinedButton.icon(onPressed: _create, icon: const Icon(Icons.add_rounded), label: const Tx('أنشئ مجموعة')),
              ]),
              const SizedBox(height: 12),
              if (snap.data!.isEmpty)
                Panel(
                  child: Muted(kid
                      ? 'اطلب من وليّ أمرك أو معلّمك رمز المجموعة لتنضم إليها.'
                      : 'أنشئ فصلًا لطلابك، أو مجموعة لعائلتك، أو مجموعة دراسة مع زملائك، وشارك رمزها معهم.'),
                ),
              for (final m in snap.data!)
                Builder(builder: (_) {
                  final g = (m['groups'] as Map?) ?? {};
                  final owner = m['role'] == 'owner';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => openPage(context, '${g['name']}', GroupPage(group: Map<String, dynamic>.from(g))).then((_) => _reload()),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(children: [
                            CircleAvatar(
                              backgroundColor: MC.peach.withValues(alpha: 0.18),
                              child: Icon(g['kind'] == 'class' ? Icons.school_rounded : (g['kind'] == 'family' ? Icons.family_restroom_rounded : Icons.groups_rounded), color: MC.peach),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('${g['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                                Text('${groupKinds[g['kind']] ?? ''}${owner ? ' · أنت المالك' : ''}', style: const TextStyle(color: MC.muted, fontSize: 12.5)),
                              ]),
                            ),
                            const Icon(Icons.chevron_left_rounded),
                          ]),
                        ),
                      ),
                    ),
                  );
                }),
            ]),
          );
        },
      );
}

/// صفحة المجموعة: الترتيب، والمحادثة، والأنشطة، ولوحة المتابعة للمالك
class GroupPage extends StatefulWidget {
  final Map<String, dynamic> group;
  const GroupPage({super.key, required this.group});
  @override
  State<GroupPage> createState() => _GroupPageState();
}

class _GroupPageState extends State<GroupPage> {
  Map get g => widget.group;
  bool get owner => g['owner'] == Cloud.uid;

  @override
  Widget build(BuildContext context) {
    final tabs = [Tab(text: tr('الترتيب')), Tab(text: tr('المحادثة')), Tab(text: tr('الأنشطة')), Tab(text: tr('الواجبات')), if (owner) Tab(text: tr('لوحة المتابعة'))];
    return DefaultTabController(
      length: tabs.length,
      child: Column(children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Row(children: [
            Expanded(child: Text('${groupKinds[g['kind']] ?? ''} · الرمز:', style: const TextStyle(color: MC.muted))),
            SelectableText('${g['code']}', style: enText(20, weight: FontWeight.w800, color: MC.plum).copyWith(letterSpacing: 3)),
            IconButton(
              tooltip: tr('نسخ الرمز'),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: '${g['code']}'));
                snack(context, 'نُسخ الرمز؛ أرسله لمن تريد ضمّه ✓');
              },
              icon: const Icon(Icons.copy_rounded),
            ),
            if (!owner)
              TextButton(
                onPressed: () async {
                  await Cloud.db.from('group_members').delete().eq('group_id', g['id']).eq('user_id', Cloud.uid);
                  if (context.mounted) Navigator.of(context).maybePop();
                },
                child: const Tx('مغادرة'),
              ),
          ]),
        ),
        Material(
          color: Colors.white,
          child: TabBar(labelColor: MC.coral, indicatorColor: MC.coral, unselectedLabelColor: MC.muted, isScrollable: true, tabAlignment: TabAlignment.start, tabs: tabs),
        ),
        Expanded(
          child: TabBarView(children: [
            _GroupBoard(groupId: '${g['id']}'),
            _GroupChat(groupId: '${g['id']}'),
            _Activities(groupId: '${g['id']}', owner: owner),
            AssignmentsTab(groupId: '${g['id']}', owner: owner),
            if (owner) _Dashboard(groupId: '${g['id']}', groupName: '${g['name'] ?? ''}'),
          ]),
        ),
      ]),
    );
  }
}

class _GroupBoard extends StatelessWidget {
  final String groupId;
  const _GroupBoard({required this.groupId});
  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: Cloud.db.rpc('leaderboard', params: {'p_week': weekKey(), 'p_group': groupId}),
        builder: (context, snap) {
          if (snap.hasError) return PageBody(children: [ErrorText(Cloud.err(snap.error!))]);
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          return PageBody(children: [
            const Muted('مسابقة الأسبوع داخل المجموعة: الأكثر نقاطًا هذا الأسبوع في الأعلى.', size: 12.5),
            const SizedBox(height: 8),
            LeaderboardList(rows: snap.data as List),
          ]);
        },
      );
}

class _GroupChat extends StatelessWidget {
  final String groupId;
  const _GroupChat({required this.groupId});
  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: Cloud.db.from('rooms').select().eq('group_id', groupId).maybeSingle(),
        builder: (context, snap) {
          if (snap.hasError) return PageBody(children: [ErrorText(Cloud.err(snap.error!))]);
          if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          if (snap.data == null) return const PageBody(children: [Muted('لا توجد غرفة لهذه المجموعة.')]);
          return RoomChat(room: snap.data!);
        },
      );
}

/// لوحة المتابعة للمعلّم ووليّ الأمر (10.7)
class _Dashboard extends StatelessWidget {
  final String groupId, groupName;
  const _Dashboard({required this.groupId, required this.groupName});

  Future<List> _load() async {
    final members = await Cloud.db.from('group_members').select('user_id, role').eq('group_id', groupId);
    final ids = [for (final m in members) if (m['role'] != 'owner') '${m['user_id']}'];
    if (ids.isEmpty) return [];
    await Cloud.people(ids);
    final rows = await Cloud.db.from('progress_summary').select().inFilter('user_id', ids);
    final byId = {for (final r in rows) '${r['user_id']}': r};
    return [for (final id in ids) {'id': id, 'p': Cloud.person(id), 's': byId[id]}];
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List>(
        future: _load(),
        builder: (context, snap) {
          if (snap.hasError) return PageBody(children: [ErrorText(Cloud.err(snap.error!))]);
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final list = snap.data!;
          return PageBody(children: [
            if (list.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GradientButton(
                  label: 'تقرير الفصل PDF',
                  icon: Icons.picture_as_pdf_rounded,
                  onPressed: () => openPage(
                    context,
                    'تقرير الفصل',
                    ClassReportScreen(groupName: groupName, members: [
                      for (final m in list)
                        {'name': '${(m['p'] as Map?)?['display_name'] ?? '…'}', 'avatar': '${(m['p'] as Map?)?['avatar'] ?? '🙂'}', 's': m['s']},
                    ]),
                  ),
                ),
              ),
            ClassCompareCard(summaries: [for (final m in list) m['s'] as Map?]),
            const SizedBox(height: 10),
            const Panel(
              color: MC.tealSoft,
              child: Tx('ترى هنا تقدّم كل عضو كما يُزامنه تطبيقه: النقاط والسلسلة ودقائق الأسبوع ومستوى المهارات. يتحدّث تلقائيًا عند كل مزامنة.',
                  style: TextStyle(height: 1.6)),
            ),
            if (list.isEmpty) const Panel(child: Muted('لا أعضاء بعد. شارك رمز المجموعة مع طلابك أو أبنائك.')),
            for (final m in list) _member(m),
          ]);
        },
      );

  Widget _member(Map m) {
    final p = (m['p'] as Map?) ?? {};
    final s = (m['s'] as Map?);
    final skills = ((s?['skills'] as Map?) ?? {});
    final upd = DateTime.tryParse('${s?['updated_at']}')?.toLocal();
    final stale = upd == null || DateTime.now().difference(upd).inDays >= 3;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Text('${p['avatar'] ?? '🙂'}', style: const TextStyle(fontSize: 26)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${p['display_name'] ?? '…'}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              Text(upd == null ? 'لم يزامن بعد' : 'آخر نشاط: ${dayKey(upd)}', style: TextStyle(color: stale ? MC.coral : MC.muted, fontSize: 12)),
            ]),
          ),
          if (stale) const Pill('يحتاج متابعة', bg: MC.coralSoft, fg: MC.coral),
          Builder(
            builder: (context) => PopupMenuButton<bool>(
              tooltip: tr('أرسل التقرير لوليّ الأمر'),
              icon: const Icon(Icons.share_rounded, color: MC.violet),
              onSelected: (wa) => shareReport(context, memberReportText('${p['display_name'] ?? ''}', s), whatsapp: wa),
              itemBuilder: (_) => [
                PopupMenuItem(value: true, child: Tx('أرسل عبر واتساب')),
                PopupMenuItem(value: false, child: Tx('مشاركة…')),
              ],
            ),
          ),
        ]),
        if (s != null) ...[
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            Pill('${s['xp']} نقطة', bg: MC.goldPale, fg: MC.goldDeep, icon: Icons.star_rounded),
            Pill('هذا الأسبوع ${s['week_xp']}', icon: Icons.trending_up_rounded),
            Pill('سلسلة ${s['streak']}', bg: MC.coralSoft, fg: MC.coral, icon: Icons.local_fire_department_rounded),
            Pill('${s['minutes_week']} دقيقة/أسبوع', bg: MC.skySoft, fg: MC.deep, icon: Icons.timer_rounded),
            Pill('${s['words']} كلمة', bg: MC.mintSoft, fg: MC.ok, icon: Icons.style_rounded),
            Pill(levelAr['${s['level']}'] ?? '${s['level']}', bg: MC.line, fg: MC.ink, icon: Icons.flag_rounded),
          ]),
          const SizedBox(height: 10),
          for (final k in AppState.skills)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(children: [
                SizedBox(width: 72, child: Text(AppState.skillAr[k]!, style: const TextStyle(fontSize: 12))),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: ((skills[k] as num?)?.toDouble() ?? 0) / 100,
                      minHeight: 7,
                      backgroundColor: MC.line,
                      valueColor: AlwaysStoppedAnimation(((skills[k] as num?) ?? 0) >= 60 ? MC.ok : MC.peach),
                    ),
                  ),
                ),
                SizedBox(width: 40, child: Text(skills[k] == null ? '—' : '${skills[k]}%', textAlign: TextAlign.end, style: const TextStyle(fontSize: 12))),
              ]),
            ),
          if (((s['recent'] as List?) ?? []).isNotEmpty) ...[
            const SizedBox(height: 6),
            const Tx('آخر النتائج', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
            for (final h in (s['recent'] as List).take(4))
              Text('${h['d']} · ${h['type']} · ${h['score']}', textDirection: TextDirection.ltr, style: const TextStyle(color: MC.muted, fontSize: 12)),
          ],
        ],
      ]),
    );
  }
}

/// الأنشطة الجماعية (7.8)
class _Activities extends StatefulWidget {
  final String groupId;
  final bool owner;
  const _Activities({required this.groupId, required this.owner});
  @override
  State<_Activities> createState() => _ActivitiesState();
}

class _ActivitiesState extends State<_Activities> {
  late Future<List> data = _load();

  Future<List> _load() async => await Cloud.db.from('group_activities').select().eq('group_id', widget.groupId).order('created_at', ascending: false);

  void _reload() => setState(() => data = _load());

  Future<void> _create() async {
    final r = await openPage<bool>(context, 'نشاط جديد', _NewActivity(groupId: widget.groupId));
    if (r == true) _reload();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List>(
        future: data,
        builder: (context, snap) {
          if (snap.hasError) return PageBody(children: [ErrorText(Cloud.err(snap.error!))]);
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: PageBody(children: [
              if (widget.owner) GradientButton(label: 'نشاط جماعي جديد', icon: Icons.add_task_rounded, onPressed: _create),
              const SizedBox(height: 10),
              if (snap.data!.isEmpty)
                Panel(child: Muted(widget.owner ? 'أضف نشاطًا: مشكلة يحلّها الأعضاء معًا، أو قرارًا يختارون فيه، أو مناظرة.' : 'لا أنشطة بعد. سيضيفها مالك المجموعة.')),
              for (final a in snap.data!)
                Panel(
                  padding: const EdgeInsets.all(14),
                  child: InkWell(
                    onTap: () => openPage(context, 'نشاط جماعي', ActivityPage(activity: Map<String, dynamic>.from(a), owner: widget.owner)).then((_) => _reload()),
                    child: Row(children: [
                      Icon(a['kind'] == 'decision' ? Icons.how_to_vote_rounded : (a['kind'] == 'debate' ? Icons.forum_rounded : Icons.lightbulb_rounded), color: MC.violet),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${a['title']}', textDirection: TextDirection.ltr, style: enText(15.5, weight: FontWeight.w800)),
                          Text(const {'problem': 'حلّ مشكلة', 'decision': 'اتخاذ قرار', 'debate': 'مناظرة'}[a['kind']] ?? '', style: const TextStyle(color: MC.muted, fontSize: 12)),
                        ]),
                      ),
                      const Icon(Icons.chevron_left_rounded),
                    ]),
                  ),
                ),
            ]),
          );
        },
      );
}

class _NewActivity extends StatefulWidget {
  final String groupId;
  const _NewActivity({required this.groupId});
  @override
  State<_NewActivity> createState() => _NewActivityState();
}

class _NewActivityState extends State<_NewActivity> {
  final title = TextEditingController();
  final prompt = TextEditingController();
  final topic = TextEditingController();
  final opts = TextEditingController();
  String kind = 'problem';
  bool busy = false;
  String err = '';

  @override
  void dispose() {
    for (final c in [title, prompt, topic, opts]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> suggest() async {
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await AiService(s.settings).askJson(Prompts.groupActivity(s.profile?.level ?? 'b1', kind, topic.text, s.isKid), quick: true);
      if (r is Map) {
        title.text = '${r['title'] ?? ''}';
        prompt.text = '${r['prompt'] ?? ''}';
        opts.text = ((r['options'] as List?) ?? []).map((e) => '$e').where((e) => e.trim().isNotEmpty).join('\n');
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    if (title.text.trim().length < 2 || prompt.text.trim().isEmpty) {
      setState(() => err = 'اكتب عنوانًا ونصّ النشاط.');
      return;
    }
    setState(() => busy = true);
    try {
      await Cloud.db.from('group_activities').insert({
        'group_id': widget.groupId,
        'title': title.text.trim(),
        'prompt': prompt.text.trim(),
        'kind': kind,
        'options': kind == 'problem' ? [] : opts.text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
        'created_by': Cloud.uid,
      });
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() => err = Cloud.err(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        Choice<String>(
          options: const [('problem', 'حلّ مشكلة'), ('decision', 'اتخاذ قرار'), ('debate', 'مناظرة')],
          value: kind,
          onChanged: (v) => setState(() => kind = v),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: TextField(controller: topic, decoration: InputDecoration(hintText: tr('موضوع (اختياري) ليقترح سُهيل نشاطًا')))),
          const SizedBox(width: 8),
          FilledButton.tonalIcon(onPressed: busy ? null : suggest, icon: const Icon(Icons.auto_awesome_rounded), label: const Tx('اقترح')),
        ]),
        const SizedBox(height: 12),
        Directionality(textDirection: TextDirection.ltr, child: TextField(controller: title, decoration: InputDecoration(labelText: 'Title'))),
        const SizedBox(height: 10),
        Directionality(textDirection: TextDirection.ltr, child: TextField(controller: prompt, minLines: 4, maxLines: 10, decoration: InputDecoration(labelText: 'Task'))),
        if (kind != 'problem') ...[
          const SizedBox(height: 10),
          Directionality(
            textDirection: TextDirection.ltr,
            child: TextField(controller: opts, minLines: 2, maxLines: 6, decoration: InputDecoration(labelText: 'Options (one per line)')),
          ),
        ],
        const SizedBox(height: 12),
        GradientButton(label: 'انشر النشاط', icon: Icons.send_rounded, busy: busy, onPressed: save),
        ErrorText(err),
      ]);
}

class ActivityPage extends StatefulWidget {
  final Map<String, dynamic> activity;
  final bool owner;
  const ActivityPage({super.key, required this.activity, required this.owner});
  @override
  State<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<ActivityPage> {
  late Future<(List, List)> data = _load();
  final answer = TextEditingController();
  int? choice;
  bool busy = false;

  Map get a => widget.activity;
  List<String> get options => ((a['options'] as List?) ?? []).map((e) => '$e').toList();

  @override
  void dispose() {
    answer.dispose();
    super.dispose();
  }

  Future<(List, List)> _load() async {
    final posts = await Cloud.db.from('activity_posts').select().eq('activity_id', a['id']).order('created_at');
    final ids = [for (final p in posts) p['id']];
    final votes = ids.isEmpty ? [] : await Cloud.db.from('activity_votes').select().inFilter('post_id', ids);
    await Cloud.people([for (final p in posts) '${p['user_id']}']);
    final mine = posts.where((p) => p['user_id'] == Cloud.uid).toList();
    if (mine.isNotEmpty && answer.text.isEmpty) {
      answer.text = '${mine.first['body']}';
      choice = mine.first['choice'] as int?;
    }
    return (posts as List, votes as List);
  }

  void _reload() => setState(() => data = _load());

  Future<void> post() async {
    if (answer.text.trim().length < 3) return;
    setState(() => busy = true);
    try {
      await Cloud.db.from('activity_posts').upsert(
        {'activity_id': a['id'], 'user_id': Cloud.uid, 'body': answer.text.trim(), 'choice': choice},
        onConflict: 'activity_id,user_id',
      );
      final s = AppScope.read(context);
      s.track('write');
      s.addXp(8);
      _reload();
    } catch (e) {
      if (mounted) snack(context, Cloud.err(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> vote(int postId, bool on) async {
    try {
      if (on) {
        await Cloud.db.from('activity_votes').insert({'post_id': postId, 'user_id': Cloud.uid});
      } else {
        await Cloud.db.from('activity_votes').delete().eq('post_id', postId).eq('user_id', Cloud.uid);
      }
      _reload();
    } catch (e) {
      if (mounted) snack(context, Cloud.err(e));
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<(List, List)>(
        future: data,
        builder: (context, snap) {
          final posts = snap.data?.$1 ?? const [];
          final votes = snap.data?.$2 ?? const [];
          final counts = <int, int>{};
          for (final o in posts) {
            if (o['choice'] != null) counts[o['choice'] as int] = (counts[o['choice'] as int] ?? 0) + 1;
          }
          return PageBody(children: [
            Directionality(textDirection: TextDirection.ltr, child: Text('${a['title']}', style: enText(21, weight: FontWeight.w800))),
            const SizedBox(height: 8),
            Panel(child: Directionality(textDirection: TextDirection.ltr, child: Text('${a['prompt']}', style: enText(15.5, height: 1.6)))),
            if (options.isNotEmpty) ...[
              const SectionTitle('اختر'),
              for (final (i, o) in options.indexed)
                RadioListTile<int>(
                  value: i,
                  groupValue: choice,
                  onChanged: (v) => setState(() => choice = v),
                  title: Text(o, textDirection: TextDirection.ltr),
                  secondary: Pill('${counts[i] ?? 0}', bg: MC.line, fg: MC.ink),
                ),
            ],
            const SectionTitle('إجابتك'),
            Directionality(
              textDirection: TextDirection.ltr,
              child: TextField(controller: answer, minLines: 3, maxLines: 8, maxLength: 1200, decoration: InputDecoration(hintText: 'Write your idea / reason in English…')),
            ),
            GradientButton(label: 'انشر', icon: Icons.send_rounded, busy: busy, onPressed: post),
            const SectionTitle('أفكار المجموعة'),
            if (snap.connectionState == ConnectionState.waiting) const Center(child: CircularProgressIndicator()),
            if (snap.hasError) ErrorText(Cloud.err(snap.error!)),
            for (final p in posts)
              Builder(builder: (_) {
                final n = votes.where((v) => v['post_id'] == p['id']).length;
                final voted = votes.any((v) => v['post_id'] == p['id'] && v['user_id'] == Cloud.uid);
                final mine = p['user_id'] == Cloud.uid;
                final who = Cloud.person('${p['user_id']}');
                return Panel(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Expanded(child: Text('${who?['avatar'] ?? '🙂'} ${who?['display_name'] ?? '…'}${mine ? ' (أنت)' : ''}', style: const TextStyle(fontWeight: FontWeight.w800, color: MC.violet))),
                      if (p['choice'] != null && (p['choice'] as int) < options.length) Pill(options[p['choice'] as int], bg: MC.skySoft, fg: MC.deep),
                    ]),
                    const SizedBox(height: 4),
                    Text('${p['body']}', textDirection: TextDirection.ltr, style: enText(14.5, height: 1.5)),
                    Row(children: [
                      const Spacer(),
                      if (!mine)
                        TextButton.icon(
                          onPressed: () => vote(p['id'] as int, !voted),
                          icon: Icon(voted ? Icons.thumb_up_alt_rounded : Icons.thumb_up_off_alt_rounded, size: 18),
                          label: Text('$n'),
                        )
                      else
                        Text('👍 $n', style: const TextStyle(color: MC.muted)),
                      if (widget.owner && !mine)
                        IconButton(
                          tooltip: tr('حذف'),
                          onPressed: () async {
                            await Cloud.db.from('activity_posts').delete().eq('id', p['id']);
                            _reload();
                          },
                          icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        ),
                    ]),
                  ]),
                );
              }),
          ]);
        },
      );
}
