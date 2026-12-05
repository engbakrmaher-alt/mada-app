import 'package:flutter/material.dart';

import '../ai.dart';
import '../characters.dart';
import '../prompts.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

// =====================================================================
// 🎓 المدرّس الذكي: اسأل أي سؤال، أو اكتب جملة ليصحّحها، أو اطلب تمرينًا.
// =====================================================================

class _Msg {
  final bool me;
  final String text;
  final List<Map> examples;
  final Map? practice;
  int? picked;
  _Msg(this.me, this.text, {this.examples = const [], this.practice});
}

class TeacherScreen extends StatefulWidget {
  const TeacherScreen({super.key});
  @override
  State<TeacherScreen> createState() => _TeacherScreenState();
}

class _TeacherScreenState extends State<TeacherScreen> {
  final input = TextEditingController();
  final scroll = ScrollController();
  final msgs = <_Msg>[];
  bool busy = false;
  String err = '';

  static const quick = [
    'ما الفرق بين make و do؟',
    'صحّح جملتي: He go to work yesterday.',
    'أعطني تمرينًا على المضارع التام',
    'كيف أبدأ رسالة بريد رسمية؟',
    'اشرح لي متى أستخدم a و an و the',
    'علّمني خمس عبارات للاجتماعات',
  ];

  @override
  void dispose() {
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scroll.hasClients) {
          scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
        }
      });

  Future<void> send([String? preset]) async {
    final q = (preset ?? input.text).trim();
    if (q.isEmpty || busy) return;
    final s = AppScope.read(context);
    input.clear();
    final history = [for (final m in msgs.reversed.take(8).toList().reversed) (m.me ? 'me' : 'ai', m.text)];
    setState(() {
      msgs.add(_Msg(true, q));
      busy = true;
      err = '';
    });
    _toEnd();
    try {
      final r = await AiService(s.settings).askJson(Prompts.teacher(s.profile ?? Profile(), history, q), quick: true);
      if (r is! Map) throw AiError('وصل الرد بشكل غير متوقع.');
      final ex = ((r['examples'] as List?) ?? []).whereType<Map>().toList();
      final pr = r['practice'] is Map && ((r['practice'] as Map)['options'] is List) ? r['practice'] as Map : null;
      setState(() => msgs.add(_Msg(false, '${r['reply'] ?? ''}'.trim(), examples: ex, practice: pr)));
    } catch (e) {
      setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
      _toEnd();
    }
  }

  static const _lav = Color(0xFFF1EEFF);
  static const _purple = Color(0xFF6D5BD0);

  @override
  Widget build(BuildContext context) {
    final tiles = [
      (Icons.lightbulb_rounded, 'اشرح لي', 'أي قاعدة أو كلمة', 'اشرح لي ', const Color(0xFF6D5BD0)),
      (Icons.spellcheck_rounded, 'صحّح جملتي', 'وأخبرني بالسبب', 'صحّح جملتي: ', MC.sky),
      (Icons.quiz_rounded, 'اختبرني', 'تمرين على موضوع', 'أعطني تمرينًا على ', MC.mint),
    ];
    return Container(
      color: _lav,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: double.infinity),
          child: Column(children: [
            Expanded(
              child: ListView(controller: scroll, padding: const EdgeInsets.fromLTRB(18, 14, 18, 16), children: [
                if (msgs.isEmpty) ...[
                  const SizedBox(height: 10),
                  // الكرة المضيئة والترحيب
                  Center(
                    child: Container(
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(colors: [_purple.withValues(alpha: 0.35), _lav.withValues(alpha: 0)]),
                      ),
                      child: const Center(child: Sohail(size: 112, talking: true)),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Center(child: Tx('مرحبًا، أنا سُهيل 👋', style: display(24, color: MC.ink))),
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Tx('مدرّسك الشخصي المتاح دائمًا. كيف أساعدك اليوم؟', style: TextStyle(color: MC.muted)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(children: [
                    for (final (k, t) in tiles.indexed) ...[
                      if (k > 0) const SizedBox(width: 10),
                      Expanded(
                        child: Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () {
                              input.text = t.$4;
                              input.selection = TextSelection.collapsed(offset: input.text.length);
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
                              child: Column(children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(color: t.$5.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
                                  child: Icon(t.$1, color: t.$5),
                                ),
                                const SizedBox(height: 8),
                                Text(t.$2, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                                Text(t.$3, textAlign: TextAlign.center, style: const TextStyle(color: MC.muted, fontSize: 11.5)),
                              ]),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ]),
                  const SizedBox(height: 18),
                  const Muted('أو جرّب سؤالًا جاهزًا:', size: 13),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final q in quick)
                      ActionChip(
                        label: Text(q, style: const TextStyle(fontSize: 13)),
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFFDCD6FA)),
                        onPressed: () => send(q),
                      ),
                  ]),
                ],
                for (final m in msgs) m.me ? _mine(m) : _teacher(m),
                if (busy)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Row(children: [
                      Sohail(size: 36, talking: true),
                      SizedBox(width: 8),
                      Tx('سُهيل يكتب…', style: TextStyle(color: MC.muted)),
                    ]),
                  ),
                if (err.isNotEmpty) ErrorText(err),
              ]),
            ),
            // شريط الكتابة على شكل كبسولة
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
              child: Container(
                padding: const EdgeInsetsDirectional.only(start: 16, end: 6, top: 6, bottom: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: const Color(0xFFDCD6FA), width: 1.5),
                  boxShadow: [BoxShadow(color: _purple.withValues(alpha: 0.12), blurRadius: 20, offset: const Offset(0, 8))],
                ),
                child: Row(children: [
                  Expanded(
                    child: TextField(
                      controller: input,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => send(),
                      decoration: const InputDecoration(
                        hintText: 'اسأل سُهيل أي شيء عن الإنجليزية…',
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: Material(
                      color: Colors.transparent,
                      child: Ink(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(colors: [Color(0xFF8B7CF6), _purple]),
                          shape: BoxShape.circle,
                        ),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: busy ? null : () => send(),
                          child: Center(
                            child: busy
                                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Icon(Icons.arrow_upward_rounded, color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _mine(_Msg m) => Align(
        alignment: AlignmentDirectional.centerStart,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10, top: 4),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          constraints: const BoxConstraints(maxWidth: 560),
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xFF8B7CF6), Color(0xFF6D5BD0)]),
            borderRadius: BorderRadiusDirectional.only(
              topStart: Radius.circular(20),
              topEnd: Radius.circular(20),
              bottomEnd: Radius.circular(20),
              bottomStart: Radius.circular(6),
            ),
          ),
          child: Text(m.text, style: const TextStyle(color: Colors.white, height: 1.6)),
        ),
      );

  Widget _teacher(_Msg m) {
    final p = m.practice;
    final opts = p == null ? const <String>[] : ((p['options'] as List?) ?? []).map((e) => '$e').toList();
    final ans = (p?['answer'] as num?)?.toInt() ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Padding(padding: EdgeInsets.only(top: 4), child: Sohail(size: 38)),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: MC.line),
              boxShadow: MS.soft,
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SelectableText(m.text, style: const TextStyle(height: 1.75, fontSize: 15, color: MC.ink)),
              for (final x in m.examples)
                Container(
                  margin: const EdgeInsets.only(top: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: const Color(0xFFF1EEFF), borderRadius: BorderRadius.circular(14)),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        En('${x['en']}', style: enText(15, color: MC.deep, weight: FontWeight.w600)),
                        Muted('${x['ar'] ?? ''}', size: 13),
                      ]),
                    ),
                    SpeakButton('${x['en']}', bg: Colors.white),
                  ]),
                ),
              if (p != null && opts.isNotEmpty) ...[
                const SizedBox(height: 12),
                Row(children: [
                  const Icon(Icons.quiz_rounded, size: 18, color: MC.goldDeep),
                  const SizedBox(width: 6),
                  Tx('تمرين سريع', style: display(14, color: MC.goldText)),
                ]),
                const SizedBox(height: 6),
                En('${p['q']}', style: enText(15, color: MC.ink, weight: FontWeight.w600)),
                const SizedBox(height: 8),
                for (final (k, o) in opts.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Material(
                      color: m.picked == null ? MC.bg : (k == ans ? MC.mintSoft : (k == m.picked ? MC.coralSoft : MC.bg)),
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: m.picked != null
                            ? null
                            : () {
                                setState(() => m.picked = k);
                                final s = AppScope.read(context);
                                if (k == ans) {
                                  s.addXp(3);
                                } else {
                                  s.addMistake('grammar', '${p['q']}'.replaceAll('___', o),
                                      '${p['q']}'.replaceAll('___', ans < opts.length ? opts[ans] : '___'), '${p['why_ar'] ?? ''}');
                                }
                              },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          child: Directionality(
                            textDirection: TextDirection.ltr,
                            child: Row(children: [
                              Expanded(child: Text(o, style: enText(14.5, color: MC.ink))),
                              if (m.picked != null && k == ans) const Icon(Icons.check_circle_rounded, color: MC.ok, size: 18),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (m.picked != null) Muted('${p['why_ar'] ?? ''}', size: 13),
              ],
            ]),
          ),
        ),
      ]),
    );
  }
}
