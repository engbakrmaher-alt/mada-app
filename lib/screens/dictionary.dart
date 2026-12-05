import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../ai.dart';
import '../characters.dart';
import '../prompts.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'daily.dart';

// =====================================================================
// 📖 القاموس العالمي + 🌍 الترجمة الفورية
// القاموس: الذكاء الاصطناعي للمعنى العربي والأمثلة، و dictionaryapi.dev
// (مجاني) للتعريفات الإنجليزية الإضافية.
// الترجمة: تبدأ تلقائيًا بعد توقفك عن الكتابة بلحظة.
// =====================================================================

bool _isArabic(String s) => RegExp(r'[؀-ۿ]').hasMatch(s);

class DictionaryScreen extends StatefulWidget {
  final int initialTab;
  final String? query; // كلمة يُبحث عنها فور الفتح (من البحث العام)
  const DictionaryScreen({super.key, this.initialTab = 0, this.query});
  @override
  State<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends State<DictionaryScreen> {
  late int tab = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    return PageBody(padding: const EdgeInsets.fromLTRB(18, 8, 18, 40), children: [
      ImageBanner(
        image: Img.dictionary,
        title: const ['القاموس الذكي', 'الترجمة السياقية', 'صوّر واعرف بالإنجليزية'][tab],
        desc: const [
          'المعنى حسب السياق، والنطق والأمثلة والمرادفات في لحظة',
          'كلمات وجمل ورسائل بريد، مع شرح سياق الجملة',
          'التقط صورة لأي شيء، واعرف اسمه ووصفه بالإنجليزية',
        ][tab],
        height: 150,
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: MS.soft),
        child: Row(children: [
          for (final (i, label, icon) in [(0, 'القاموس', Icons.menu_book_rounded), (1, 'الترجمة', Icons.translate_rounded), (2, 'صوّر', Icons.photo_camera_rounded)])
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => tab = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: tab == i ? MG.ocean : null,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(icon, size: 19, color: tab == i ? Colors.white : MC.muted),
                    const SizedBox(width: 6),
                    Text(label, style: display(15, color: tab == i ? Colors.white : MC.muted)),
                  ]),
                ),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 16),
      if (tab == 0) _Dictionary(query: widget.query) else if (tab == 1) const _Translator() else const _PhotoEnglish(),
    ]);
  }
}

// ---------------------------------------------------------------- القاموس
class _Dictionary extends StatefulWidget {
  final String? query;
  const _Dictionary({this.query});
  @override
  State<_Dictionary> createState() => _DictionaryState();
}

class _DictionaryState extends State<_Dictionary> {
  final ctrl = TextEditingController();
  final ctxCtrl = TextEditingController(); // الجملة التي وردت فيها الكلمة (اختياري)
  Map? entry;
  Map? ctxEntry; // المعنى في سياق الجملة
  List<(String, String)> extra = []; // (نوع الكلمة، تعريف) من القاموس المجاني
  bool loading = false, saved = false;
  String? error;

  @override
  void initState() {
    super.initState();
    final q = widget.query?.trim() ?? '';
    if (q.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _lookup(q));
  }

  @override
  void dispose() {
    ctrl.dispose();
    ctxCtrl.dispose();
    super.dispose();
  }

  /// معنى الكلمة كما جاءت في جملة المتعلّم
  Future<void> _inContext(String q, String sentence) async {
    final s = AppScope.read(context);
    final key = 'ctx:${q.toLowerCase()}|${sentence.hashCode}';
    try {
      final cached = s.cache[key];
      final r = cached != null
          ? jsonDecode(cached)
          : await AiService(s.settings).askJson(Prompts.inContext(s.profile ?? Profile(), q, sentence), quick: true);
      if (r is! Map) return;
      if (cached == null) s.putCache(key, jsonEncode(r));
      if (mounted) setState(() => ctxEntry = r);
    } catch (_) {}
  }

  Future<void> _lookup([String? q0]) async {
    final q = (q0 ?? ctrl.text).trim();
    if (q.isEmpty) return;
    if (q0 != null) ctrl.text = q0;
    FocusScope.of(context).unfocus();
    final s = AppScope.read(context);
    setState(() {
      loading = true;
      error = null;
      saved = false;
      extra = [];
      ctxEntry = null;
    });
    final sentence = ctxCtrl.text.trim();
    if (sentence.isNotEmpty && !_isArabic(q)) _inContext(q, sentence);
    final key = 'dict:${q.toLowerCase()}';
    try {
      final cached = s.cache[key];
      final Future<dynamic> ai = cached != null
          ? Future.value(jsonDecode(cached))
          : AiService(s.settings).askJson(Prompts.dictionary(q), quick: true);
      if (!_isArabic(q)) _freeDict(q);
      final r = await ai;
      if (r is! Map) throw AiError('وصل الرد بشكل غير متوقع.');
      if (cached == null) s.putCache(key, jsonEncode(r));
      // آخر عمليات البحث
      final w = '${r['word'] ?? q}';
      final recent = (s.cache['recent_dict'] ?? '').split('|').where((x) => x.isNotEmpty && x != w).toList();
      s.putCache('recent_dict', [w, ...recent].take(12).join('|'));
      if (_isArabic(q) && '${r['word'] ?? ''}'.isNotEmpty) _freeDict('${r['word']}');
      if (mounted) setState(() => entry = r);
    } catch (e) {
      if (mounted) setState(() => error = errText(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  /// تعريفات إضافية من dictionaryapi.dev (لا تحتاج مفتاحًا).
  Future<void> _freeDict(String word) async {
    try {
      final w = word.trim().split(RegExp(r'\s+')).first;
      final res = await http
          .get(Uri.parse('https://api.dictionaryapi.dev/api/v2/entries/en/${Uri.encodeComponent(w)}'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return;
      final list = jsonDecode(res.body) as List;
      final out = <(String, String)>[];
      for (final e in list.whereType<Map>()) {
        for (final m in ((e['meanings'] as List?) ?? []).whereType<Map>()) {
          for (final d in ((m['definitions'] as List?) ?? []).whereType<Map>().take(2)) {
            out.add(('${m['partOfSpeech'] ?? ''}', '${d['definition'] ?? ''}'));
          }
        }
      }
      if (mounted) setState(() => extra = out.take(6).toList());
    } catch (_) {}
  }

  void _save() {
    final e = entry;
    if (e == null) return;
    final ex = (e['examples'] as List?)?.whereType<Map>().toList() ?? [];
    AppScope.read(context).addWords([
      Word(
        word: '${e['word']}',
        ar: ((e['ar'] as List?) ?? []).join('، '),
        tip: '${e['tip_ar'] ?? ''}',
        example: ex.isNotEmpty ? '${ex.first['en']}' : '',
        exampleAr: ex.isNotEmpty ? '${ex.first['ar']}' : '',
        date: dayKey(),
      )
    ]);
    setState(() => saved = true);
    snack(context, 'أُضيفت الكلمة إلى «كلماتي»');
  }

  List<String> _strs(dynamic v) => ((v as List?) ?? []).map((e) => '$e').where((e) => e.trim().isNotEmpty).toList();

  @override
  Widget build(BuildContext context) {
    final e = entry;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _SearchField(
        controller: ctrl,
        hint: 'اكتب كلمة بالإنجليزية أو العربية…',
        loading: loading,
        onSubmit: _lookup,
      ),
      const SizedBox(height: 8),
      Directionality(
        textDirection: TextDirection.ltr,
        child: TextField(
          controller: ctxCtrl,
          minLines: 1,
          maxLines: 2,
          onSubmitted: (_) => _lookup(),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.format_quote_rounded, color: MC.muted),
            hintText: 'Optional: the sentence where you saw it',
            helperText: 'اختياري: الصق الجملة التي رأيت فيها الكلمة لتعرف معناها في سياقها',
          ),
        ),
      ),
      if (ctxEntry != null)
        Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(gradient: MG.candy, borderRadius: BorderRadius.circular(22)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Icon(Icons.center_focus_strong_rounded, color: MC.plum, size: 20),
              const SizedBox(width: 6),
              Expanded(child: Tx('معناها في جملتك', style: display(15, weight: FontWeight.w800))),
              if ('${ctxEntry!['pos'] ?? ''}'.isNotEmpty) Pill('${ctxEntry!['pos']}', bg: Colors.white, fg: MC.plum),
            ]),
            const SizedBox(height: 6),
            Text('${ctxEntry!['meaning_ar'] ?? ''}', style: display(20, color: MC.plum, weight: FontWeight.w800)),
            Text('${ctxEntry!['explain'] ?? ''}', style: const TextStyle(color: MC.ink, height: 1.6)),
            if ('${ctxEntry!['sentence_ar'] ?? ''}'.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('ترجمة الجملة: ${ctxEntry!['sentence_ar']}', style: const TextStyle(color: MC.body, fontSize: 13)),
              ),
            for (final o in ((ctxEntry!['other_meanings'] as List?) ?? []).whereType<Map>())
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('• معنى آخر: ${o['ar']}  —  ${o['en']}', style: const TextStyle(color: MC.muted, fontSize: 12.5)),
              ),
          ]),
        ),
      if (e == null && !loading) ...[
        const SizedBox(height: 16),
        const WordOfDayCard(),
        if ((AppScope.of(context).cache['recent_dict'] ?? '').isNotEmpty) ...[
          const SizedBox(height: 16),
          Row(children: [
            const Icon(Icons.history_rounded, size: 18, color: MC.teal),
            const SizedBox(width: 6),
            Tx('آخر ما بحثت عنه', style: display(14)),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final w in (AppScope.of(context).cache['recent_dict'] ?? '').split('|').where((x) => x.isNotEmpty))
              ActionChip(
                avatar: const Icon(Icons.north_west_rounded, size: 14),
                label: Text(w, textDirection: TextDirection.ltr),
                backgroundColor: Colors.white,
                side: const BorderSide(color: MC.line),
                onPressed: () => _lookup(w),
              ),
          ]),
        ],
        const SizedBox(height: 16),
        const Muted('كلمات شائعة للبحث:', size: 13),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final w in ['deadline', 'achieve', 'reliable', 'follow up', 'يتفاوض', 'thorough'])
            ActionChip(
              label: Text(w),
              backgroundColor: Colors.white,
              side: const BorderSide(color: MC.line),
              onPressed: () => _lookup(w),
            ),
        ]),
      ],
      if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: ErrorText(error!)),
      if (e != null) ...[
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(gradient: MG.ocean, borderRadius: BorderRadius.circular(26), boxShadow: MS.glow(MC.deep)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${e['word']}', style: enText(30, color: Colors.white, weight: FontWeight.w700)),
                  ]),
                ),
              ),
              SpeakButton('${e['word']}', color: MC.night, bg: MC.goldLight),
            ]),
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: [
              if ('${e['pos'] ?? ''}'.isNotEmpty) Pill('${e['pos']}', bg: MC.goldSoft, fg: MC.goldText),
              for (final a in _strs(e['ar']))
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(99)),
                  child: Text(a, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ),
            ]),
            if ('${e['def_ar'] ?? ''}'.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('${e['def_ar']}', style: const TextStyle(color: Colors.white, height: 1.6, fontSize: 14)),
            ],
            if ('${e['def_en'] ?? ''}'.isNotEmpty)
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text('${e['def_en']}', style: TextStyle(color: Colors.white.withValues(alpha: 0.75), height: 1.5, fontSize: 13)),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        _block('أمثلة', Icons.format_quote_rounded, [
          for (final x in ((e['examples'] as List?) ?? []).whereType<Map>())
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    En('${x['en']}', style: enText(15, color: MC.ink)),
                    Muted('${x['ar']}', size: 13),
                  ]),
                ),
                SpeakButton('${x['en']}'),
              ]),
            ),
        ]),
        if (_strs(e['synonyms']).isNotEmpty || _strs(e['antonyms']).isNotEmpty)
          _block('مرادفات وأضداد', Icons.compare_arrows_rounded, [
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final w in _strs(e['synonyms']))
                ActionChip(label: Text(w), backgroundColor: MC.tealSoft, side: BorderSide.none, onPressed: () => _lookup(w)),
              for (final w in _strs(e['antonyms']))
                ActionChip(label: Text(w), backgroundColor: MC.coralSoft, side: BorderSide.none, onPressed: () => _lookup(w)),
            ]),
          ]),
        if ('${e['forms'] ?? ''}'.isNotEmpty || _strs(e['collocations']).isNotEmpty)
          _block('عائلة الكلمة وتلازماتها', Icons.hub_rounded, [
            if ('${e['forms'] ?? ''}'.isNotEmpty) En('${e['forms']}', style: enText(14, color: MC.ink)),
            const SizedBox(height: 6),
            for (final c in _strs(e['collocations'])) En('• $c', style: enText(14, color: MC.teal)),
          ]),
        if ('${e['tip_ar'] ?? ''}'.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: MC.goldSoft, borderRadius: BorderRadius.circular(18)),
            child: Row(children: [
              const Sohail(size: 46, talking: false),
              const SizedBox(width: 10),
              Expanded(child: Text('${e['tip_ar']}', style: const TextStyle(color: MC.goldText, height: 1.6))),
            ]),
          ),
        if (extra.isNotEmpty)
          _block('تعريفات من القاموس الإنجليزي', Icons.public_rounded, [
            for (final d in extra)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text.rich(TextSpan(children: [
                    TextSpan(text: '${d.$1}  ', style: const TextStyle(color: MC.coral, fontWeight: FontWeight.w700, fontSize: 12)),
                    TextSpan(text: d.$2, style: const TextStyle(color: MC.body, height: 1.5)),
                  ])),
                ),
              ),
          ]),
        GradientButton(
          label: saved ? 'محفوظة في كلماتي' : 'احفظ في كلماتي',
          icon: saved ? Icons.check_rounded : Icons.bookmark_add_rounded,
          gradient: MG.gold,
          textColor: MC.night,
          onPressed: saved ? null : _save,
        ),
      ],
    ]);
  }

  Widget _block(String title, IconData icon, List<Widget> children) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: MS.soft),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, size: 18, color: MC.teal),
            const SizedBox(width: 6),
            Text(title, style: display(15)),
          ]),
          const SizedBox(height: 10),
          ...children,
        ]),
      );
}

// ---------------------------------------------------------------- الترجمة
class _Translator extends StatefulWidget {
  const _Translator();
  @override
  State<_Translator> createState() => _TranslatorState();
}

class _TranslatorState extends State<_Translator> {
  final ctrl = TextEditingController();
  Timer? debounce;
  String mode = 'text';
  bool loading = false;
  Map? result;
  String? error;
  int _req = 0;

  static const modes = [
    ('text', 'كلمة أو جملة', Icons.short_text_rounded),
    ('email', 'بريد إلكتروني', Icons.alternate_email_rounded),
    ('formal', 'صياغة رسمية', Icons.workspace_premium_rounded),
  ];

  @override
  void dispose() {
    debounce?.cancel();
    ctrl.dispose();
    super.dispose();
  }

  bool get toArabic => !_isArabic(ctrl.text);

  void _onChanged(String _) {
    debounce?.cancel();
    setState(() {});
    if (ctrl.text.trim().isEmpty) {
      setState(() => result = null);
      return;
    }
    // الرسائل الطويلة تنتظر قليلًا أكثر حتى ينتهي المستخدم
    final wait = mode == 'text' ? 650 : 1100;
    debounce = Timer(Duration(milliseconds: wait), _translate);
  }

  Future<void> _translate() async {
    final text = ctrl.text.trim();
    if (text.isEmpty) return;
    final s = AppScope.read(context);
    final my = ++_req;
    final key = 'tr2:$mode:${text.hashCode}';
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final cached = text.length < 400 ? s.cache[key] : null;
      final r = cached != null
          ? jsonDecode(cached)
          : await AiService(s.settings).askJson(Prompts.translate(text, toArabic, mode), quick: true);
      if (my != _req || !mounted) return;
      if (r is! Map) throw AiError('وصل الرد بشكل غير متوقع.');
      if (cached == null && text.length < 400) s.putCache(key, jsonEncode(r));
      setState(() => result = r);
    } catch (e) {
      if (my == _req && mounted) setState(() => error = errText(e));
    } finally {
      if (my == _req && mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = result;
    final out = '${r?['translation'] ?? ''}';
    final outLtr = toArabic == false;
    final alts = ((r?['alternatives'] as List?) ?? []).map((e) => '$e').where((e) => e.trim().isNotEmpty).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final m in modes)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: ChoiceChip(
                avatar: Icon(m.$3, size: 17, color: mode == m.$1 ? Colors.white : MC.teal),
                label: Text(m.$2),
                selected: mode == m.$1,
                showCheckmark: false,
                selectedColor: MC.teal,
                backgroundColor: Colors.white,
                labelStyle: TextStyle(color: mode == m.$1 ? Colors.white : MC.ink, fontWeight: FontWeight.w600),
                side: const BorderSide(color: MC.line),
                onSelected: (_) {
                  setState(() => mode = m.$1);
                  if (ctrl.text.trim().isNotEmpty) _translate();
                },
              ),
            ),
        ]),
      ),
      const SizedBox(height: 12),
      // اتجاه الترجمة يُكتشف تلقائيًا
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Pill(toArabic ? 'English' : 'العربية', bg: MC.tealSoft, fg: MC.teal),
        const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Icon(Icons.swap_horiz_rounded, color: MC.goldDeep)),
        Pill(toArabic ? 'العربية' : 'English', bg: MC.goldSoft, fg: MC.goldText),
      ]),
      const SizedBox(height: 10),
      Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: MS.soft),
        child: Column(children: [
          TextField(
            controller: ctrl,
            onChanged: _onChanged,
            minLines: mode == 'text' ? 3 : 7,
            maxLines: 14,
            textDirection: _isArabic(ctrl.text) || ctrl.text.isEmpty ? TextDirection.rtl : TextDirection.ltr,
            style: const TextStyle(fontSize: 16, height: 1.6),
            decoration: InputDecoration(
              hintText: mode == 'email' ? 'الصق رسالة البريد هنا…' : 'اكتب أو الصق النص، وستظهر الترجمة فورًا…',
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
              contentPadding: const EdgeInsets.all(18),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
            child: Row(children: [
              IconButton(
                tooltip: 'لصق',
                icon: const Icon(Icons.content_paste_rounded, color: MC.muted),
                onPressed: () async {
                  final d = await Clipboard.getData('text/plain');
                  if (d?.text == null) return;
                  ctrl.text = d!.text!;
                  _onChanged('');
                },
              ),
              if (ctrl.text.isNotEmpty)
                IconButton(
                  tooltip: 'مسح',
                  icon: const Icon(Icons.close_rounded, color: MC.muted),
                  onPressed: () {
                    ctrl.clear();
                    _onChanged('');
                  },
                ),
              const Spacer(),
              Text('${ctrl.text.length}', style: const TextStyle(color: MC.muted, fontSize: 12)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(18),
        constraints: const BoxConstraints(minHeight: 120),
        decoration: BoxDecoration(gradient: MG.ocean, borderRadius: BorderRadius.circular(22), boxShadow: MS.glow(MC.deep)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Icon(Icons.translate_rounded, color: MC.goldLight, size: 18),
            const SizedBox(width: 6),
            Tx('الترجمة', style: display(14, color: MC.goldLight)),
            const Spacer(),
            if (loading)
              const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
            if (out.isNotEmpty && !loading) ...[
              if (outLtr) SpeakButton(out, color: MC.night, bg: MC.goldLight),
              IconButton(
                tooltip: 'نسخ',
                icon: const Icon(Icons.copy_rounded, color: Colors.white),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: out));
                  snack(context, 'نُسخت الترجمة');
                },
              ),
            ],
          ]),
          const SizedBox(height: 6),
          if (error != null)
            Text(error!, style: const TextStyle(color: MC.coralLight))
          else if (out.isEmpty)
            Tx('ستظهر الترجمة هنا.', style: TextStyle(color: Colors.white.withValues(alpha: 0.6)))
          else
            SelectableText(
              out,
              textDirection: outLtr ? TextDirection.ltr : TextDirection.rtl,
              style: TextStyle(color: Colors.white, fontSize: outLtr ? 16 : 17, height: 1.7),
            ),
        ]),
      ),
      if (alts.isNotEmpty) ...[
        const SizedBox(height: 12),
        const Muted('صيغ أخرى', size: 13),
        const SizedBox(height: 6),
        for (final a in alts)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: MC.line)),
            child: Text(a, textDirection: outLtr ? TextDirection.ltr : TextDirection.rtl),
          ),
      ],
      // الترجمة الحرفية مقابل التعبير الطبيعي
      if ('${r?['literal'] ?? ''}'.trim().isNotEmpty && '${r?['literal']}'.trim() != out.trim()) ...[
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: MC.line)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Tx('حرفيًا أم طبيعيًا؟', style: display(15, weight: FontWeight.w800)),
            const SizedBox(height: 8),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.close_rounded, color: MC.bad, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text('${r!['literal']}',
                    textDirection: outLtr ? TextDirection.ltr : TextDirection.rtl,
                    style: const TextStyle(color: MC.muted, decoration: TextDecoration.lineThrough, height: 1.6)),
              ),
            ]),
            const SizedBox(height: 4),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.check_rounded, color: MC.ok, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(out,
                    textDirection: outLtr ? TextDirection.ltr : TextDirection.rtl,
                    style: const TextStyle(color: MC.ink, fontWeight: FontWeight.w700, height: 1.6)),
              ),
            ]),
            if ('${r!['literal_note_ar'] ?? ''}'.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('${r!['literal_note_ar']}', style: const TextStyle(color: MC.body, fontSize: 13, height: 1.5)),
              ),
          ]),
        ),
      ],
      if ('${r?['note_ar'] ?? ''}'.trim().isNotEmpty) ...[
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: MC.goldSoft, borderRadius: BorderRadius.circular(16)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.lightbulb_rounded, color: MC.goldDeep, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text('${r!['note_ar']}', style: const TextStyle(color: MC.goldText, height: 1.6))),
          ]),
        ),
      ],
    ]);
  }
}

/// حقل بحث أنيق
class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final bool loading;
  final void Function([String?]) onSubmit;
  const _SearchField({required this.controller, required this.hint, required this.loading, required this.onSubmit});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: MS.soft),
        child: Row(children: [
          const SizedBox(width: 14),
          const Icon(Icons.search_rounded, color: MC.teal),
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => onSubmit(),
              style: const TextStyle(fontSize: 17),
              decoration: InputDecoration(
                hintText: hint,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 18),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(6),
            child: SizedBox(
              width: 52,
              height: 48,
              child: Material(
                color: Colors.transparent,
                child: Ink(
                  decoration: BoxDecoration(gradient: MG.gold, borderRadius: BorderRadius.circular(15)),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(15),
                    onTap: loading ? null : () => onSubmit(),
                    child: Center(
                      child: loading
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: MC.night))
                          : const Icon(Icons.arrow_back_rounded, color: MC.night),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      );
}

// ---------------------------------------------------------------- صوّر واعرف بالإنجليزية
class _PhotoEnglish extends StatefulWidget {
  const _PhotoEnglish();
  @override
  State<_PhotoEnglish> createState() => _PhotoEnglishState();
}

class _PhotoEnglishState extends State<_PhotoEnglish> {
  Uint8List? img;
  Map? result;
  bool busy = false;
  String? error;
  final saved = <String>{};

  Future<void> _pick(ImageSource src) async {
    final s = AppScope.read(context);
    try {
      final x = await ImagePicker().pickImage(source: src, maxWidth: 1024, maxHeight: 1024, imageQuality: 80);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      setState(() {
        img = bytes;
        result = null;
        error = null;
        busy = true;
      });
      final r = await AiService(s.settings).askJson(Prompts.imageToEnglish(s.profile ?? Profile()), quick: true, image: bytes);
      if (r is! Map) throw AiError('وصل الرد بشكل غير متوقع.');
      if (mounted) setState(() => result = r);
    } catch (e) {
      if (mounted) setState(() => error = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = result;
    final items = ((r?['items'] as List?) ?? []).whereType<Map>().toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
          child: GradientButton(
            label: 'التقط صورة',
            icon: Icons.photo_camera_rounded,
            onPressed: busy ? null : () => _pick(ImageSource.camera),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: busy ? null : () => _pick(ImageSource.gallery),
            style: OutlinedButton.styleFrom(minimumSize: const Size(64, 54)),
            icon: const Icon(Icons.photo_library_rounded),
            label: const Tx('من المعرض'),
          ),
        ),
      ]),
      const SizedBox(height: 14),
      if (img != null)
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: AspectRatio(aspectRatio: 4 / 3, child: KeepColors(child: Image.memory(img!, fit: BoxFit.cover))),
        ),
      if (busy)
        const Padding(
          padding: EdgeInsets.all(18),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Sohail(size: 48, talking: true),
            SizedBox(width: 10),
            Tx('سُهيل يتأمّل الصورة…', style: TextStyle(color: MC.muted)),
          ]),
        ),
      if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: ErrorText(error!)),
      if (img == null && !busy)
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: MC.line)),
          child: const Column(children: [
            Icon(Icons.center_focus_strong_rounded, size: 46, color: MC.teal),
            SizedBox(height: 10),
            Tx('صوّر مكتبك أو مطبخك أو أي شيء حولك، وسأخبرك بأسمائه بالإنجليزية مع أمثلة.',
                textAlign: TextAlign.center, style: TextStyle(color: MC.body, height: 1.7)),
          ]),
        ),
      if (r != null) ...[
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(gradient: MG.ocean, borderRadius: BorderRadius.circular(22)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text('${r['description'] ?? ''}', style: enText(16, color: Colors.white, height: 1.5)),
                ),
              ),
              SpeakButton('${r['description'] ?? ''}', color: MC.night, bg: MC.goldLight),
            ]),
            const SizedBox(height: 6),
            Text('${r['description_ar'] ?? ''}', style: const TextStyle(color: MC.tealText, height: 1.6)),
          ]),
        ),
        const SizedBox(height: 12),
        for (final it in items)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: MS.soft),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text('${it['en']}', textDirection: TextDirection.ltr, style: enText(18, color: MC.deep, weight: FontWeight.w700)),
                    const SizedBox(width: 8),
                    Flexible(child: Text('${it['ar'] ?? ''}', style: const TextStyle(color: MC.body))),
                  ]),
                  if ('${it['example'] ?? ''}'.isNotEmpty) En('${it['example']}', style: enText(13.5, color: MC.muted)),
                ]),
              ),
              SpeakButton('${it['en']}'),
              IconButton(
                tooltip: 'احفظ',
                onPressed: saved.contains('${it['en']}')
                    ? null
                    : () {
                        AppScope.read(context).addWords([
                          Word(word: '${it['en']}', ar: '${it['ar'] ?? ''}', example: '${it['example'] ?? ''}', date: dayKey()),
                        ]);
                        setState(() => saved.add('${it['en']}'));
                      },
                icon: Icon(saved.contains('${it['en']}') ? Icons.bookmark_rounded : Icons.bookmark_add_outlined, color: MC.teal),
              ),
            ]),
          ),
      ],
    ]);
  }
}
