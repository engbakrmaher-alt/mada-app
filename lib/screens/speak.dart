import 'dart:async';

import 'package:flutter/material.dart';

import '../characters.dart';

import '../ai.dart';
import '../prompts.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';

class _Item {
  final String kind; // ai | me | fix
  final String text, note;
  const _Item(this.kind, this.text, [this.note = '']);
}

class SpeakScreen extends StatefulWidget {
  /// عند تحديده يُفتح موقف واحد ثابت (مثل أجزاء الآيلتس) دون قائمة الاختيار
  final String? scenarioId;
  const SpeakScreen({super.key, this.scenarioId});
  @override
  State<SpeakScreen> createState() => _SpeakScreenState();
}

class _SpeakScreenState extends State<SpeakScreen> {
  late Scenario sc = widget.scenarioId == null
      ? scenarios.first
      : scenarios.firstWhere((x) => x.id == widget.scenarioId, orElse: () => scenarios.first);
  List<Scenario> get _choices => [for (final x in scenarios) if (!x.id.startsWith('ielts')) x];
  final items = <_Item>[];
  final input = TextEditingController();
  final scroll = ScrollController();
  int turns = 0;
  bool busy = false, evaluating = false, listening = false;
  String live = '', err = '';
  int secs = 0;
  Timer? clock;
  int spokenWords = 0, spokenSecs = 0; // لقياس الطلاقة عند الكلام بالصوت

  void _clock(bool on) {
    clock?.cancel();
    clock = null;
    if (on) {
      secs = 0;
      clock = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => secs++);
      });
    }
  }
  Map? report;

  @override
  void initState() {
    super.initState();
    start(sc);
  }

  @override
  void dispose() {
    clock?.cancel();
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  void start(Scenario s) {
    setState(() {
      sc = s;
      items
        ..clear()
        ..add(_Item('ai', s.opening));
      turns = 0;
      report = null;
      err = '';
      spokenWords = 0;
      spokenSecs = 0;
    });
  }

  /// بطاقات المواقف: موقف عشوائي بهدف واضح وعبارات تساعد على البدء
  void cards() {
    var i = DateTime.now().millisecond % situationCards.length;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
        final c = situationCards[i];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(gradient: MG.candy, borderRadius: BorderRadius.circular(26)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(c.icon, color: MC.plum, size: 30),
                    const SizedBox(width: 8),
                    Expanded(child: Text(c.sc.ar, style: display(21, weight: FontWeight.w800))),
                    Text('${i + 1}/${situationCards.length}', style: const TextStyle(color: MC.muted)),
                  ]),
                  const SizedBox(height: 8),
                  Text('الموقف: ${c.situation}', style: const TextStyle(height: 1.6, color: MC.ink)),
                  Text('هدفك: ${c.goal}', style: const TextStyle(height: 1.6, color: MC.plum, fontWeight: FontWeight.w700)),
                ]),
              ),
              const SizedBox(height: 12),
              const Tx('عبارات تساعدك على البدء', style: TextStyle(fontWeight: FontWeight.w800)),
              for (final p in c.phrases)
                Row(children: [
                  Expanded(child: Directionality(textDirection: TextDirection.ltr, child: Text('• $p', style: enText(15)))),
                  SpeakButton(p),
                ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => set(() => i = (i + 1) % situationCards.length),
                    icon: const Icon(Icons.shuffle_rounded),
                    label: const Tx('بطاقة أخرى'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      start(c.sc);
                    },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Tx('ابدأ الموقف'),
                  ),
                ),
              ]),
            ]),
          ),
        );
      }),
    );
  }

  List<(String, String)> get talk => [
        for (final i in items)
          if (i.kind != 'fix') (i.kind, i.text)
      ];

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scroll.hasClients) {
          scroll.animateTo(scroll.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
        }
      });

  Future<void> send() async {
    final t = input.text.trim();
    if (t.isEmpty || busy) return;
    final s = AppScope.read(context);
    if (listening) await Voice.I.stopListening();
    input.clear();
    setState(() {
      items.add(_Item('me', t));
      busy = true;
      err = '';
      live = '';
    });
    _toEnd();
    try {
      final r = await AiService(s.settings).askJson(Prompts.chatTurn(s.profile ?? Profile(), sc, talk), quick: true);
      if (r is Map) {
        final fix = r['fix'];
        if (fix is Map && '${fix['better'] ?? ''}'.trim().isNotEmpty) {
          items.add(_Item('fix', '${fix['better']}', '${fix['note_ar'] ?? ''}'));
          s.addMistake('speak', t, '${fix['better']}', '${fix['note_ar'] ?? ''}');
        }
        final reply = '${r['reply'] ?? ''}'.trim();
        if (reply.isNotEmpty) {
          items.add(_Item('ai', reply));
          if (s.settings.autoSpeak) Voice.I.say(reply);
        }
      }
      turns++;
      if (turns == 4 && !s.done('speak') && mounted) snack(context, s.award(20, 'speak'));
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
      _toEnd();
    }
  }

  Future<void> mic() async {
    if (listening) {
      await Voice.I.stopListening();
      spokenSecs += secs;
      _clock(false);
      if (mounted) setState(() => listening = false);
      return;
    }
    final ok = await Voice.I.listen(
      onText: (text, isFinal) {
        if (!mounted) return;
        setState(() {
          if (isFinal) {
            spokenWords += RegExp(r"[A-Za-z']+").allMatches(text).length;
            input.text = input.text.isEmpty ? text : '${input.text} $text';
            live = '';
          } else {
            live = text;
          }
        });
      },
      onStop: () {
        if (listening) spokenSecs += secs;
        _clock(false);
        if (mounted) setState(() => listening = false);
      },
    );
    if (!mounted) return;
    _clock(ok);
    setState(() {
      listening = ok;
      if (!ok) err = 'الميكروفون غير متاح على هذا الجهاز. اكتب ردّك في الخانة، أو استخدم التطبيق على الهاتف للتحدّث بصوتك.';
    });
  }

  Future<void> evaluate() async {
    if (talk.where((m) => m.$1 == 'me').length < 2) {
      setState(() => err = 'أجب مرتين على الأقل حتى أستطيع تقييمك.');
      return;
    }
    final s = AppScope.read(context);
    setState(() {
      evaluating = true;
      err = '';
    });
    try {
      final r = await AiService(s.settings).askJson(Prompts.talkReport(s.profile ?? Profile(), sc, talk));
      if (r is Map) {
        report = r;
        s.addHistory('speak', '${r['level'] ?? ''}');
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => evaluating = false);
      _toEnd();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(controller: scroll, children: [
      ImageBanner(
        image: sc.ielts ? Img.ielts : Img.speak,
        title: widget.scenarioId == null ? 'استوديو المحادثة' : sc.ar,
        desc: 'أجب بصوتك أو بالكتابة، وستجد بعد كل رد تصحيحًا سريعًا بالعربية.',
        height: 140,
      ),
      const SizedBox(height: 16),
      if (widget.scenarioId == null) ...[
        SectionTitle('اختر موقفًا', action: 'بطاقات المواقف', onAction: cards),
        Choice<Scenario>(
          options: [for (final s in _choices) (s, s.ar)],
          value: sc,
          onChanged: start,
        ),
        const SizedBox(height: 14),
      ],
      // الاستوديو: لوحة كحلية داكنة بزر الميكروفون المضيء
      Container(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1A1D24), Color(0xFF0D0F14)]),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xFFFF7A1A).withValues(alpha: 0.18)),
          boxShadow: [BoxShadow(color: const Color(0xFFFF7A1A).withValues(alpha: 0.12), blurRadius: 40, offset: const Offset(0, 16))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final i in items) _bubble(context, i),
          if (busy)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Row(children: [
                Sohail(size: 30, talking: true),
                SizedBox(width: 8),
                Tx('يكتب…', style: TextStyle(color: MC.tealText)),
              ]),
            ),
          const SizedBox(height: 6),
          MicOrb(active: listening, onTap: mic),
          Center(
            child: Text(listening ? 'LISTENING… أستمع إليك' : 'اضغط على الميكروفون وتحدّث بالإنجليزية',
                style: display(14, color: listening ? Colors.white : MC.tealText, weight: FontWeight.w600)),
          ),
          if (listening)
            Center(
              child: Text(mmss(secs),
                  textDirection: TextDirection.ltr, style: enText(24, color: Colors.white, weight: FontWeight.w700)),
            ),
          if (live.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Center(child: En(live, style: enText(15, color: MC.rim))),
            ),
          const SizedBox(height: 14),
          // الكتابة بديلًا عن الصوت
          Container(
            padding: const EdgeInsetsDirectional.only(start: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            ),
            child: Row(children: [
              Expanded(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: TextField(
                    controller: input,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => send(),
                    style: const TextStyle(color: Colors.white),
                    cursorColor: MC.sea,
                    decoration: InputDecoration(
                      hintText: 'Type or speak your answer…',
                      hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.45)),
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(6),
                child: SizedBox(
                  width: 46,
                  height: 46,
                  child: Material(
                    color: Colors.transparent,
                    child: Ink(
                      decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFFF9A3D), Color(0xFFFF5A1A)]), borderRadius: BorderRadius.circular(14)),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: busy ? null : send,
                        child: Center(
                          child: busy
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: evaluating ? null : evaluate,
            style: TextButton.styleFrom(foregroundColor: MC.goldLight),
            icon: const Icon(Icons.insights_rounded),
            label: Text(evaluating ? 'جارٍ التقييم…' : 'أنهِ المحادثة وقيّم مستواي'),
          ),
          if (err.isNotEmpty) Text(err, style: const TextStyle(color: MC.coralLight)),
        ]),
      ),
      const SizedBox(height: 14),
      if (report != null) _Fluency(talk: talk, words: spokenWords, secs: spokenSecs),
      if (report != null) TalkReport(report!),
      if (report != null) _SelfCheck(key: ValueKey(report.hashCode)),
    ]);
  }

  Widget _bubble(BuildContext context, _Item i) {
    if (i.kind == 'fix') {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: MC.mint.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: const BorderDirectional(start: BorderSide(color: MC.mint, width: 4)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.auto_fix_high_rounded, size: 16, color: MC.mint),
            const SizedBox(width: 6),
            Expanded(child: En(i.text, style: enText(14.5, color: Colors.white, weight: FontWeight.w600))),
          ]),
          if (i.note.isNotEmpty) Text(i.note, style: const TextStyle(fontSize: 13.5, color: MC.tealText, height: 1.6)),
        ]),
      );
    }
    final me = i.kind == 'me';
    final s = AppScope.of(context);
    final bubble = Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: me ? const LinearGradient(colors: [Color(0xFF3A3F4B), Color(0xFF2A2E37)]) : null,
        color: me ? null : Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: me ? null : Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(me ? 'أنت' : 'سُهيل · المدرّس', style: TextStyle(color: me ? Colors.white70 : const Color(0xFFFFA45C), fontSize: 11.5)),
        const SizedBox(height: 2),
        Row(mainAxisSize: MainAxisSize.min, children: [
          Flexible(
            child: Text(i.text, textDirection: TextDirection.ltr, style: const TextStyle(color: Colors.white, height: 1.5, fontSize: 15)),
          ),
          if (!me)
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'استمع',
              icon: const Icon(Icons.volume_up_rounded, size: 20, color: Color(0xFFFFA45C)),
              onPressed: () => Voice.I.say(i.text),
            ),
        ]),
      ]),
    );
    return Align(
      alignment: me ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.82),
        child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (me) ...[UserAvatar(size: 32, profile: s.profile), const SizedBox(width: 8)],
          Flexible(child: bubble),
          if (!me) ...[const SizedBox(width: 8), const Sohail(size: 34)],
        ]),
      ),
    );
  }
}

class TalkReport extends StatelessWidget {
  final Map r;
  const TalkReport(this.r);

  List<String> _list(Object? v) => v is List ? v.map((e) => '$e').toList() : const [];

  @override
  Widget build(BuildContext context) {
    final phrases = (r['phrases'] is List ? r['phrases'] as List : const []).whereType<Map>().toList();
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${r['level'] ?? ''}',
              textDirection: TextDirection.ltr,
              style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w700, color: AppColors.stamp, height: 1)),
          const SizedBox(width: 10),
          const Expanded(child: Muted('تقدير مستواك في هذه المحادثة')),
        ]),
        const SizedBox(height: 10),
        Text('${r['summary_ar'] ?? ''}'),
        const SizedBox(height: 14),
        const H2('ما أحسنت فيه'),
        for (final x in _list(r['strengths_ar'])) Text('• $x'),
        const SizedBox(height: 14),
        const H2('لتتحسّن أكثر'),
        for (final x in _list(r['tips_ar'])) Text('• $x'),
        const SizedBox(height: 14),
        const H2('عبارات تستخدمها في المرة القادمة'),
        for (final p in phrases)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  En('${p['en'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w500)),
                  Muted('${p['ar'] ?? ''}'),
                ]),
              ),
              SpeakButton('${p['en'] ?? ''}'),
            ]),
          ),
      ]),
    );
  }
}


// =====================================================================
// 🪞 التقييم الذاتي بعد المحادثة: يقيّم المتعلّم نفسه، ويحدّد ما سيحسّنه
// =====================================================================
class _SelfCheck extends StatefulWidget {
  const _SelfCheck({super.key});
  @override
  State<_SelfCheck> createState() => _SelfCheckState();
}

class _SelfCheckState extends State<_SelfCheck> {
  static const qs = [
    ('confidence', 'كم كنت واثقًا وأنت تتكلّم؟'),
    ('words', 'هل وجدت الكلمات التي أردتها؟'),
    ('understand', 'هل فهمت كلام المحاور بسهولة؟'),
  ];
  final rate = <String, int>{};
  final note = TextEditingController();
  bool saved = false;

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  void save() {
    final s = AppScope.read(context);
    final total = rate.values.fold<int>(0, (a, b) => a + b);
    s.addHistory('selfcheck', '$total/15');
    if (note.text.trim().isNotEmpty) s.addMistake('speak', 'هدفي القادم', note.text.trim(), 'من التقييم الذاتي');
    s.addXp(5);
    setState(() => saved = true);
  }

  @override
  Widget build(BuildContext context) {
    final low = rate.entries.where((e) => e.value <= 2).map((e) => e.key).toList();
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26), boxShadow: MS.soft),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(Icons.self_improvement_rounded, color: MC.violet),
          const SizedBox(width: 8),
          Expanded(child: Tx('قيّم نفسك', style: display(18, weight: FontWeight.w800))),
          if (saved) const Pill('حُفظ', bg: MC.mintSoft, fg: MC.ok, icon: Icons.check_rounded),
        ]),
        const Tx('رأيك في أدائك مهم مثل تقييم سُهيل. اختر من ١ إلى ٥.', style: TextStyle(color: MC.muted, fontSize: 13)),
        const SizedBox(height: 10),
        for (final q in qs) ...[
          Text(q.$2, style: const TextStyle(fontWeight: FontWeight.w700, color: MC.ink)),
          Row(children: [
            for (var n = 1; n <= 5; n++)
              IconButton(
                tooltip: '$n',
                onPressed: saved ? null : () => setState(() => rate[q.$1] = n),
                icon: Icon(
                  (rate[q.$1] ?? 0) >= n ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: (rate[q.$1] ?? 0) >= n ? MC.gold : MC.muted,
                ),
              ),
          ]),
        ],
        TextField(
          controller: note,
          enabled: !saved,
          decoration: const InputDecoration(hintText: 'ما الشيء الواحد الذي ستحسّنه في المحادثة القادمة؟'),
        ),
        if (low.isNotEmpty && !saved)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              low.contains('words')
                  ? 'نصيحة: احفظ خمس عبارات جاهزة لهذا الموقف قبل المحادثة القادمة، من «مركز المفردات».'
                  : low.contains('understand')
                      ? 'نصيحة: اطلب من المحاور الإبطاء بقول: Could you say that more slowly, please?'
                      : 'نصيحة: ابدأ بجمل قصيرة تعرفها جيدًا؛ الثقة تأتي مع التكرار.',
              style: const TextStyle(color: MC.plum, fontSize: 13, height: 1.5),
            ),
          ),
        const SizedBox(height: 12),
        if (!saved)
          GradientButton(
            label: 'احفظ تقييمي',
            icon: Icons.save_rounded,
            onPressed: rate.length == qs.length ? save : null,
          ),
      ]),
    );
  }
}


// =====================================================================
// 🃏 بطاقات المواقف (تبدأ محادثة بموقف وهدف وعبارات مساعدة)
// =====================================================================
class SituationCard {
  final Scenario sc;
  final String situation, goal;
  final List<String> phrases;
  final IconData icon;
  const SituationCard(this.sc, this.situation, this.goal, this.phrases, this.icon);
}

const situationCards = [
  SituationCard(Scenario('c_late', 'تأخّر الطلب', 'a shop; you are the shop assistant, and the learner is a customer whose online order is late', "Hello, thanks for calling. How can I help you today?"),
      'طلبت شيئًا عبر الإنترنت ولم يصل منذ أسبوع.', 'اعرف سبب التأخير واحصل على موعد تسليم جديد.',
      ["I'm calling about my order.", 'It was supposed to arrive last week.', 'Could you tell me when it will arrive?'], Icons.local_shipping_rounded),
  SituationCard(Scenario('c_raise', 'طلب علاوة', 'a meeting with your manager; you are the manager, and the learner asks for a raise', "Come in, have a seat. You wanted to talk to me about something?"),
      'تعمل منذ سنتين وحققت نتائج جيدة.', 'اطلب زيادة في الراتب بأدب، واذكر إنجازين.',
      ["I'd like to talk about my salary.", 'Over the last year, I have…', 'I believe my results show…'], Icons.trending_up_rounded),
  SituationCard(Scenario('c_doctor', 'حجز موعد', 'a clinic reception; you are the receptionist', "Good morning, City Clinic. How can I help?"),
      'تشعر بألم في ظهرك وتريد زيارة الطبيب.', 'احجز موعدًا قريبًا واسأل عن المطلوب إحضاره.',
      ["I'd like to make an appointment.", 'Is there anything available this week?', 'Do I need to bring anything?'], Icons.medical_services_rounded),
  SituationCard(Scenario('c_lost', 'ضللت الطريق', 'a street in London; you are a friendly local, and the learner is lost', "Hi, you look a bit lost. Can I help you?"),
      'أنت سائح وتبحث عن محطة القطار.', 'اسأل عن الطريق وتأكّد أنك فهمت الاتجاهات.',
      ['Excuse me, how do I get to the station?', 'Is it far from here?', 'So I turn left at the bank?'], Icons.map_rounded),
  SituationCard(Scenario('c_present', 'عرض مشروعك', 'a work presentation; you are a manager in the audience; after the learner presents, ask two or three follow-up questions about budget, timeline and risks', "Thanks for joining. Could you start by giving us a quick overview of your project?"),
      'ستعرض مشروعك أمام الإدارة لثلاث دقائق.', 'قدّم المشروع بوضوح وأجب عن أسئلة المتابعة.',
      ["Today I'd like to present…", 'The main goal is…', "That's a good question. Let me explain…"], Icons.co_present_rounded),
  SituationCard(Scenario('c_hotel', 'مشكلة في الغرفة', 'a hotel front desk; you are the receptionist', "Good evening, front desk. How can I help you?"),
      'مكيّف غرفتك في الفندق لا يعمل.', 'اشرح المشكلة واطلب إصلاحها أو تغيير الغرفة.',
      ["There's a problem with my room.", "The air conditioning isn't working.", 'Could I change rooms, please?'], Icons.hotel_rounded),
  SituationCard(Scenario('c_neighbour', 'جار مزعج', 'friendly talk between neighbours; you are the neighbour who plays loud music at night', "Oh, hi! Is everything OK?"),
      'جارك يشغّل موسيقى عالية كل ليلة.', 'اطلب منه خفض الصوت بلطف دون خلاف.',
      ['Sorry to bother you, but…', 'I have to wake up early for work.', 'Would you mind turning it down a bit?'], Icons.music_off_rounded),
  SituationCard(Scenario('c_return', 'إرجاع منتج', 'a clothes shop; you are the shop assistant', "Hi there, how can I help?"),
      'اشتريت قميصًا ومقاسه غير مناسب.', 'أرجعه واطلب مقاسًا آخر أو استرداد المال.',
      ["I'd like to return this shirt.", "It doesn't fit.", 'Can I get a refund or exchange it?'], Icons.assignment_return_rounded),
];

// =====================================================================
// ⏱️ تقرير الطلاقة: سرعة الكلام، طول الردود، تنوّع الكلمات، كلمات الحشو
// =====================================================================
class _Fluency extends StatelessWidget {
  final List<(String, String)> talk;
  final int words, secs;
  const _Fluency({required this.talk, required this.words, required this.secs});

  @override
  Widget build(BuildContext context) {
    final mine = [for (final t in talk) if (t.$1 == 'me') t.$2];
    final all = mine.expand((m) => RegExp(r"[A-Za-z']+").allMatches(m.toLowerCase()).map((x) => x.group(0)!)).toList();
    final perTurn = mine.isEmpty ? 0 : all.length / mine.length;
    final variety = all.isEmpty ? 0 : all.toSet().length / all.length * 100;
    const fillers = {'um', 'uh', 'er', 'erm', 'hmm', 'like', 'actually', 'basically'};
    final fill = all.where(fillers.contains).length;
    final wpm = secs >= 10 ? (words / (secs / 60)).round() : null;
    Widget tile(String v, String l, IconData i, Color c) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(color: c.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(18)),
            child: Column(children: [
              Icon(i, color: c),
              Text(v, style: display(20, color: c, weight: FontWeight.w800)),
              Text(l, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, color: MC.body)),
            ]),
          ),
        );
    String advice;
    if (wpm != null && wpm < 70) {
      advice = 'سرعتك ${wpm} كلمة في الدقيقة؛ الكلام الطبيعي بين ١٠٠ و١٥٠. جرّب جملًا قصيرة تعرفها جيدًا لتقلّ التوقفات.';
    } else if (perTurn < 6) {
      advice = 'ردودك قصيرة. أضف سببًا أو مثالًا بعد كل إجابة: because… / for example…';
    } else if (fill > 3) {
      advice = 'استخدمت كلمات حشو $fill مرات. توقّف لحظة بصمت بدلها؛ الصمت القصير أفضل من um.';
    } else {
      advice = 'طلاقة جيدة! جرّب الآن كلمات أقوى من «عبارات تستخدمها في المرة القادمة».';
    }
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const H2('تقرير الطلاقة'),
        Row(children: [
          tile(wpm == null ? '—' : '$wpm', 'كلمة في الدقيقة${wpm == null ? '\n(بالصوت فقط)' : ''}', Icons.speed_rounded, MC.coral),
          tile(perTurn.toStringAsFixed(1), 'كلمة في كل ردّ', Icons.short_text_rounded, MC.violet),
          tile('${variety.round()}%', 'تنوّع الكلمات', Icons.auto_awesome_rounded, MC.sky),
          tile('$fill', 'كلمات حشو', Icons.more_horiz_rounded, MC.peach),
        ]),
        const SizedBox(height: 10),
        Text(advice, style: const TextStyle(height: 1.6, color: MC.ink)),
      ]),
    );
  }
}
