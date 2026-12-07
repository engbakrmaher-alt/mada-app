import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ai.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';
import '../world_data.dart';

// =====================================================================
// 🧑‍🤝‍🧑 شخصيات مدى: شخصيات ثابتة تتذكّرك، وتتطوّر صداقتكما، وتعرف بعضها
// =====================================================================

const _kChars = 'mada_chars', _kMem = 'mada_char_mem';

class CharStore {
  static Future<List<WCharacter>> custom() async {
    final p = await SharedPreferences.getInstance();
    try {
      return [for (final m in jsonDecode(p.getString(_kChars) ?? '[]') as List) WCharacter.fromJson(m as Map)];
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveCustom(WCharacter c) async {
    final l = (await custom()).where((x) => x.id != c.id).toList()..add(c);
    final p = await SharedPreferences.getInstance();
    await p.setString(_kChars, jsonEncode([for (final x in l) x.toJson()]));
  }

  static Future<void> removeCustom(String id) async {
    final l = (await custom()).where((x) => x.id != id).toList();
    final p = await SharedPreferences.getInstance();
    await p.setString(_kChars, jsonEncode([for (final x in l) x.toJson()]));
  }

  /// {id: {facts: [...], msgs: n}}
  static Future<Map<String, dynamic>> memory() async {
    final p = await SharedPreferences.getInstance();
    try {
      return Map<String, dynamic>.from(jsonDecode(p.getString(_kMem) ?? '{}') as Map);
    } catch (_) {
      return {};
    }
  }

  static Future<void> setMemory(String id, List<String> facts, int msgs) async {
    final m = await memory();
    m[id] = {'facts': facts.take(10).toList(), 'msgs': msgs};
    final p = await SharedPreferences.getInstance();
    await p.setString(_kMem, jsonEncode(m));
  }
}

/// مستوى الصداقة من عدد الرسائل
(int, String) friendship(int msgs) {
  const names = ['تعارف', 'معرفة', 'صديق', 'صديق مقرّب', 'رفيق', 'رفيق العمر'];
  final l = math.min(5, msgs ~/ 10);
  return (l, names[l]);
}

// ------------------------------------------------------------------ صورة رمزية متحركة
class AnimatedAvatar extends StatefulWidget {
  final String emoji;
  final Color color;
  final double size;
  final bool talking;
  const AnimatedAvatar({super.key, required this.emoji, required this.color, this.size = 64, this.talking = false});
  @override
  State<AnimatedAvatar> createState() => _AnimatedAvatarState();
}

class _AnimatedAvatarState extends State<AnimatedAvatar> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: a,
        builder: (context, _) {
          final t = a.value * 2 * math.pi;
          final s = widget.talking ? 1 + math.sin(t * 4).abs() * 0.08 : 1 + math.sin(t) * 0.03;
          return Transform.translate(
            offset: Offset(0, math.sin(t) * 2),
            child: Transform.scale(
              scale: s,
              child: Container(
                width: widget.size,
                height: widget.size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [widget.color.withValues(alpha: 0.25), widget.color.withValues(alpha: 0.55)]),
                  border: Border.all(color: widget.color, width: 3),
                  boxShadow: [BoxShadow(color: widget.color.withValues(alpha: 0.35), blurRadius: widget.talking ? 18 : 8)],
                ),
                child: Text(widget.emoji, style: TextStyle(fontSize: widget.size * 0.55)),
              ),
            ),
          );
        },
      );
}

// ------------------------------------------------------------------ البوابة
class CharactersHub extends StatefulWidget {
  const CharactersHub({super.key});
  @override
  State<CharactersHub> createState() => _CharactersHubState();
}

class _CharactersHubState extends State<CharactersHub> {
  List<WCharacter> mine = [];
  Map<String, dynamic> mem = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final c = await CharStore.custom();
    final m = await CharStore.memory();
    if (mounted) {
      setState(() {
        mine = c;
        mem = m;
      });
    }
  }

  Future<void> _open(WCharacter c) async {
    await openPage(context, c.name, CharChatScreen(char: c));
    _load();
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        const Panel(
          color: MC.tealSoft,
          child: Tx('شخصيات تعيش في عالم مدى: تتذكّر أحاديثك معها، وتكبر صداقتكما كلما تحدّثتما، وتعرف بعضها بعضًا. ذاكرتها على جهازك فقط وتستطيع حذفها.'),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          ActionChip(
            avatar: const Text('🎨'),
            label: const Tx('استوديو الشخصيات', style: TextStyle(fontWeight: FontWeight.w800)),
            onPressed: () async {
              await openPage(context, 'استوديو الشخصيات', const CharStudioScreen());
              _load();
            },
          ),
          ActionChip(avatar: const Text('🎓'), label: const Tx('شبكة الخبراء', style: TextStyle(fontWeight: FontWeight.w800)), onPressed: () => openPage(context, 'شبكة الخبراء', const ExpertsScreen())),
          ActionChip(avatar: const Text('⚖️'), label: const Tx('احكم بين شخصيتين', style: TextStyle(fontWeight: FontWeight.w800)), onPressed: () => openPage(context, 'احكم بين شخصيتين', const ConflictScreen())),
          ActionChip(avatar: const Text('🌐'), label: const Tx('أساليب التواصل بين الثقافات', style: TextStyle(fontWeight: FontWeight.w800)), onPressed: () => openPage(context, 'بين الثقافات', const CultureScreen())),
        ]),
        const SizedBox(height: 12),
        for (final c in [...worldCharacters, ...mine]) _tile(c),
      ]);

  Widget _tile(WCharacter c) {
    final msgs = ((mem[c.id] as Map?)?['msgs'] as num?)?.toInt() ?? 0;
    final (lvl, name) = friendship(msgs);
    final custom = !worldCharacters.any((x) => x.id == c.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => _open(c),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              AnimatedAvatar(emoji: c.emoji, color: c.color, size: 58),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(c.name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16.5)),
                  Text(c.roleAr, style: const TextStyle(color: MC.muted)),
                  const SizedBox(height: 4),
                  Row(children: [
                    for (var i = 0; i < 5; i++) Icon(i < lvl ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: 15, color: MC.coral),
                    const SizedBox(width: 6),
                    Tx(name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
              if (custom)
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () async {
                    await CharStore.removeCustom(c.id);
                    _load();
                  },
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ محادثة الشخصية
class CharChatScreen extends StatefulWidget {
  final WCharacter char;
  const CharChatScreen({super.key, required this.char});
  @override
  State<CharChatScreen> createState() => _CharChatScreenState();
}

class _CharChatScreenState extends State<CharChatScreen> {
  final msgs = <(bool, String, String)>[]; // (الشخصية؟, النص, تصحيح)
  final input = TextEditingController();
  List<String> facts = [];
  Map<String, dynamic> allMem = {};
  int total = 0;
  String mood = '';
  bool swapped = false, busy = false, talking = false, listening = false;
  String err = '';

  WCharacter get c => widget.char;
  AppSettings? _settings; // يُحفظ لتلخيص الذاكرة عند الخروج

  @override
  void initState() {
    super.initState();
    CharStore.memory().then((m) {
      if (!mounted) return;
      setState(() {
        allMem = m;
        facts = [for (final f in ((m[c.id] as Map?)?['facts'] as List? ?? const [])) '$f'];
        total = ((m[c.id] as Map?)?['msgs'] as num?)?.toInt() ?? 0;
      });
      _send(null);
    });
  }

  @override
  void dispose() {
    _remember();
    input.dispose();
    Voice.I.stopSpeaking();
    Voice.I.stopListening();
    super.dispose();
  }

  String get _universe {
    final lines = <String>[];
    for (final o in worldCharacters) {
      if (o.id == c.id) continue;
      final f = ((allMem[o.id] as Map?)?['facts'] as List?) ?? const [];
      if (f.isNotEmpty) lines.add('${o.name} knows: ${f.take(2).join('; ')}');
    }
    return lines.take(3).join('\n');
  }

  Future<void> _send(String? text) async {
    final s = AppScope.read(context);
    if (text != null && text.trim().isNotEmpty) {
      msgs.add((false, text.trim(), ''));
      total++;
      input.clear();
    }
    setState(() {
      busy = true;
      err = '';
    });
    final (lvl, _) = friendship(total);
    try {
      final r = await AiService(s.settings).askJson('''You are ${c.persona}. You live in the "Mada" English-learning world with other characters (Emma the barista, Mr. Lee the manager, Dr. Sara, Leo the kid, Captain Nova, Grandpa Joe).
Talk with an Arab learner of English at CEFR ${(s.profile?.level ?? 'b1').toUpperCase()}. Stay in character, warm and safe; 1–3 short sentences; end with something the learner can answer.
Friendship level with the learner: $lvl/5 — at higher levels be more personal and use slightly richer language.
${facts.isEmpty ? 'You are meeting the learner for the first time.' : 'What you remember about the learner: ${facts.join('; ')}.'}
${_universe.isEmpty ? '' : 'Things your friends in the Mada world told you:\n$_universe'}
${mood.isEmpty ? '' : 'The learner says they feel $mood today — adapt your tone kindly (do not analyse their emotions).'}
${swapped ? 'ROLE SWAP: now the learner plays YOUR job (${c.roleAr}) and you play a customer/visitor who needs their help.' : ''}
Conversation:
${msgs.isEmpty ? '(greet the learner and start)' : msgs.map((m) => '${m.$1 ? c.name : 'Learner'}: ${m.$2}').join('\n')}
Return ONLY JSON: {"reply":"your next line","fix":"if the learner's last line had a mistake, the corrected line; otherwise empty"}''', quick: true);
      if (r is Map) {
        if (msgs.isNotEmpty && !msgs.last.$1 && '${r['fix'] ?? ''}'.trim().isNotEmpty) {
          final l = msgs.removeLast();
          msgs.add((false, l.$2, '${r['fix']}'));
        }
        final reply = '${r['reply'] ?? ''}';
        msgs.add((true, reply, ''));
        if (text != null) s.addXp(1);
        setState(() => talking = true);
        await Voice.I.sayWith(reply, tone: c.pitch);
        if (mounted) setState(() => talking = false);
        if (total > 0 && total % 6 == 0) _remember();
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// تلخيص ما عرفته الشخصية عنك (حقائق قصيرة، تُحفظ على جهازك فقط)
  Future<void> _remember() async {
    final learner = msgs.where((m) => !m.$1).map((m) => m.$2).toList();
    if (learner.isEmpty) {
      await CharStore.setMemory(c.id, facts, total);
      return;
    }
    final st = _settings;
    if (st == null) return;
    try {
      final r = await AiService(st).askJson('''From these lines the learner said, extract up to 4 short, harmless facts worth remembering for future friendly chats (hobbies, plans, likes). Never store health, religion, politics, addresses, phone numbers or other sensitive data.
Lines: ${learner.join(' | ')}
Existing facts: ${facts.join('; ')}
Return ONLY JSON: {"facts":["short fact in English"]}''', quick: true);
      if (r is Map) {
        final nf = [for (final f in (r['facts'] as List? ?? const [])) '$f'];
        facts = {...facts, ...nf}.toList();
        if (facts.length > 10) facts = facts.sublist(facts.length - 10);
      }
    } catch (_) {}
    await CharStore.setMemory(c.id, facts, total);
  }

  Future<void> _mic() async {
    if (!Voice.I.micSupported) {
      snack(context, 'المايك غير مدعوم هنا؛ اكتب رسالتك.');
      return;
    }
    setState(() => listening = true);
    await Voice.I.listen(
      listenFor: const Duration(seconds: 20),
      pauseFor: const Duration(seconds: 3),
      onText: (x, fin) {
        input.text = x;
        if (fin && mounted) {
          setState(() => listening = false);
          _send(x);
        }
      },
      onStop: () {
        if (mounted) setState(() => listening = false);
      },
    );
  }

  void _memorySheet() => showModalBottomSheet(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, set) => Padding(
            padding: const EdgeInsets.all(16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Tx('ما يتذكّره ${c.name} عنك', style: display(17)),
              const SizedBox(height: 8),
              if (facts.isEmpty) const Muted('لا شيء بعد.'),
              for (final f in [...facts])
                ListTile(
                  dense: true,
                  title: En(f),
                  trailing: IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      facts.remove(f);
                      CharStore.setMemory(c.id, facts, total);
                      set(() {});
                      setState(() {});
                    },
                  ),
                ),
              TextButton(
                onPressed: () {
                  facts.clear();
                  CharStore.setMemory(c.id, facts, total);
                  set(() {});
                },
                child: const Tx('امسح الذاكرة كلها'),
              ),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    _settings = AppScope.of(context).settings;
    final (lvl, name) = friendship(total);
    return PageBody(children: [
      Panel(
        child: Row(children: [
          AnimatedAvatar(emoji: c.emoji, color: c.color, size: 72, talking: talking),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(c.name, style: display(19)),
              Text(c.roleAr, style: const TextStyle(color: MC.muted)),
              Tx('الصداقة: $name ($lvl/5)', style: const TextStyle(fontWeight: FontWeight.w700, color: MC.coral)),
            ]),
          ),
          IconButton(tooltip: tr('ما يتذكّره عنك'), onPressed: _memorySheet, icon: const Icon(Icons.psychology_alt_rounded, color: MC.violet)),
        ]),
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
        const Tx('مزاجك:'),
        for (final m in const [('😊', 'happy'), ('😐', 'okay'), ('😴', 'tired'), ('😟', 'worried'), ('🤩', 'excited')])
          ChoiceChip(label: Text(m.$1), selected: mood == m.$2, onSelected: (v) => setState(() => mood = v ? m.$2 : '')),
        FilterChip(
          label: const Tx('🔄 بدّل الأدوار'),
          selected: swapped,
          onSelected: (v) {
            setState(() => swapped = v);
            _send(null);
          },
        ),
      ]),
      const SizedBox(height: 10),
      for (final m in msgs)
        Align(
          alignment: m.$1 ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
          child: Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.all(12),
            constraints: const BoxConstraints(maxWidth: 540),
            decoration: BoxDecoration(color: m.$1 ? Colors.white : c.color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(18)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                Flexible(child: En(m.$2)),
                if (m.$1) InkWell(onTap: () => Voice.I.sayWith(m.$2, tone: c.pitch), child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.volume_up_rounded, size: 18, color: MC.teal))),
              ]),
              if (m.$3.isNotEmpty) En('✓ ${m.$3}', style: const TextStyle(color: MC.teal, fontWeight: FontWeight.w700, fontSize: 13)),
            ]),
          ),
        ),
      if (busy) const Padding(padding: EdgeInsets.all(10), child: Center(child: CircularProgressIndicator())),
      ErrorText(err),
      const SizedBox(height: 6),
      Row(children: [
        Expanded(
          child: TextField(
            controller: input,
            textDirection: TextDirection.ltr,
            onSubmitted: busy ? null : _send,
            decoration: InputDecoration(hintText: tr('اكتب بالإنجليزية…'), border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(24)))),
          ),
        ),
        IconButton.filledTonal(onPressed: busy || listening ? null : _mic, icon: Icon(listening ? Icons.graphic_eq_rounded : Icons.mic_rounded)),
        IconButton.filled(onPressed: busy ? null : () => _send(input.text), icon: const Icon(Icons.send_rounded)),
      ]),
    ]);
  }
}

// ------------------------------------------------------------------ استوديو الشخصيات
class CharStudioScreen extends StatefulWidget {
  const CharStudioScreen({super.key});
  @override
  State<CharStudioScreen> createState() => _CharStudioScreenState();
}

class _CharStudioScreenState extends State<CharStudioScreen> {
  final name = TextEditingController(), role = TextEditingController();
  String emoji = '🧙';
  String trait = 'friendly';
  double pitch = 1.0;
  Color color = const Color(0xFF7C5CFF);
  static const emojis = ['🧙', '🧛', '🧚', '🦸', '🧑‍🎤', '🧑‍🔬', '🧑‍🌾', '🕵️', '🤖', '👽', '🐱', '🦁', '🐼', '🦄', '👸', '🤴'];
  static const traits = {'friendly': 'ودود', 'funny': 'مرح', 'wise': 'حكيم', 'grumpy': 'متذمّر طريف', 'adventurous': 'مغامر', 'shy': 'خجول'};
  static const colors = [Color(0xFF7C5CFF), Color(0xFFFF5FA8), Color(0xFF14A3B8), Color(0xFFFF8A3D), Color(0xFF22B07D), Color(0xFFE5484D)];

  @override
  void dispose() {
    name.dispose();
    role.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        Center(child: AnimatedAvatar(emoji: emoji, color: color, size: 110)),
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center, children: [
          for (final e in emojis)
            InkWell(
              onTap: () => setState(() => emoji = e),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(shape: BoxShape.circle, color: emoji == e ? color.withValues(alpha: 0.25) : null),
                child: Text(e, style: const TextStyle(fontSize: 28)),
              ),
            ),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 8, alignment: WrapAlignment.center, children: [
          for (final c in colors)
            GestureDetector(
              onTap: () => setState(() => color = c),
              child: CircleAvatar(radius: 16, backgroundColor: c, child: color == c ? const Icon(Icons.check, color: Colors.white, size: 18) : null),
            ),
        ]),
        const SizedBox(height: 10),
        TextField(controller: name, textDirection: TextDirection.ltr, decoration: InputDecoration(labelText: tr('الاسم (بالإنجليزية)'), border: const OutlineInputBorder())),
        const SizedBox(height: 8),
        TextField(controller: role, decoration: InputDecoration(labelText: tr('الدور أو المهنة'), hintText: tr('ساحر في مكتبة، بائع في سوق…'), border: const OutlineInputBorder())),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final t in traits.entries) ChoiceChip(label: Tx(t.value), selected: trait == t.key, onSelected: (_) => setState(() => trait = t.key)),
        ]),
        Row(children: [
          const Tx('نبرة الصوت:'),
          Expanded(child: Slider(value: pitch, min: 0.6, max: 1.6, onChanged: (v) => setState(() => pitch = v))),
          IconButton(onPressed: () => Voice.I.sayWith('Hello! Nice to meet you.', tone: pitch), icon: const Icon(Icons.volume_up_rounded)),
        ]),
        GradientButton(
          label: 'احفظ الشخصية',
          icon: Icons.save_rounded,
          onPressed: () async {
            if (name.text.trim().isEmpty || role.text.trim().isEmpty) {
      snack(context, 'اكتب الاسم والدور.');
      return;
    }
            final c = WCharacter('c${DateTime.now().millisecondsSinceEpoch}', name.text.trim(), emoji, role.text.trim(),
                '${name.text.trim()}, a $trait character whose role is: ${role.text.trim()} (described in Arabic; play it in English)', pitch, color);
            await CharStore.saveCustom(c);
            if (context.mounted) Navigator.pop(context);
          },
        ),
      ]);
}

// ------------------------------------------------------------------ شبكة الخبراء
class ExpertsScreen extends StatefulWidget {
  const ExpertsScreen({super.key});
  @override
  State<ExpertsScreen> createState() => _ExpertsScreenState();
}

class _ExpertsScreenState extends State<ExpertsScreen> {
  int sel = 0;
  final q = TextEditingController();
  bool busy = false;
  String err = '';
  Map? res;

  Future<void> _ask() async {
    if (q.text.trim().isEmpty) return;
    final s = AppScope.read(context);
    final e = worldExperts[sel];
    setState(() {
      busy = true;
      err = '';
      res = null;
    });
    try {
      final r = await AiService(s.settings).askJson('''You are a friendly ${e.$2} in an English-learning app, teaching ${e.$4}. Learner level CEFR ${(s.profile?.level ?? 'b1').toUpperCase()}.
The learner asks (maybe in Arabic or English): "${q.text.trim()}"
Answer in simple English (3–6 sentences), general educational information only; if the question needs a real professional, say so kindly. Return ONLY JSON:
{"answer_en":"...","answer_ar":"Modern Standard Arabic summary","terms":[{"en":"key term","ar":"meaning"}],"better_question":"the learner's question rewritten in correct English"}''');
      if (r is Map) {
        res = r;
        s.addXp(2);
        Voice.I.say('${r['answer_en'] ?? ''}');
      }
    } catch (x) {
      err = errText(x);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    q.dispose();
    Voice.I.stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final (i, e) in worldExperts.indexed) ChoiceChip(label: Tx('${e.$1} ${e.$3}'), selected: sel == i, onSelected: (_) => setState(() => sel = i)),
        ]),
        const SizedBox(height: 6),
        const Muted('معلومات تعليمية عامة لتعلّم المصطلحات، وليست استشارة طبية أو قانونية أو مهنية.'),
        const SizedBox(height: 8),
        TextField(controller: q, maxLines: 3, decoration: InputDecoration(labelText: tr('اسأل الخبير (بالعربية أو الإنجليزية)'), border: const OutlineInputBorder())),
        const SizedBox(height: 8),
        GradientButton(label: busy ? 'لحظة…' : 'اسأل', icon: Icons.school_rounded, onPressed: busy ? null : _ask),
        ErrorText(err),
        if (res != null)
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [Text('${worldExperts[sel].$1} ${worldExperts[sel].$2}', style: display(16)), const Spacer(), SpeakButton('${res!['answer_en']}')]),
              En('${res!['answer_en']}', style: const TextStyle(height: 1.6)),
              Text('${res!['answer_ar'] ?? ''}', style: const TextStyle(color: MC.muted, height: 1.6)),
              const SizedBox(height: 6),
              for (final t in (res!['terms'] as List? ?? const []).whereType<Map>()) En('• ${t['en']} — ${t['ar']}'),
              if ('${res!['better_question'] ?? ''}'.isNotEmpty) ...[
                const SizedBox(height: 6),
                En('✏️ ${res!['better_question']}', style: const TextStyle(color: MC.teal, fontWeight: FontWeight.w700)),
              ],
            ]),
          ),
      ]);
}

// ------------------------------------------------------------------ احكم بين شخصيتين
class ConflictScreen extends StatefulWidget {
  const ConflictScreen({super.key});
  @override
  State<ConflictScreen> createState() => _ConflictScreenState();
}

class _ConflictScreenState extends State<ConflictScreen> {
  Map? conflict, eval;
  final input = TextEditingController();
  bool busy = false;
  String err = '';
  late List<WCharacter> pair = ([...worldCharacters]..shuffle()).take(2).toList();

  Future<void> _start() async {
    final s = AppScope.read(context);
    pair = ([...worldCharacters]..shuffle()).take(2).toList();
    setState(() {
      busy = true;
      err = '';
      conflict = null;
      eval = null;
      input.clear();
    });
    try {
      final r = await AiService(s.settings).askJson('''Create a light, safe everyday disagreement between ${pair[0].persona} and ${pair[1].persona} (e.g. planning an event, sharing a space). Level CEFR ${(s.profile?.level ?? 'b1').toUpperCase()}.
Return ONLY JSON: {"topic_en":"...","topic_ar":"...","a":"what ${pair[0].name} says (2 sentences)","b":"what ${pair[1].name} says (2 sentences)"}''');
      if (r is Map) conflict = r;
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _judge() async {
    if (input.text.trim().split(' ').length < 5) {
      snack(context, 'اكتب اقتراحك في جملة أو جملتين على الأقل.');
      return;
    }
    final s = AppScope.read(context);
    setState(() => busy = true);
    try {
      final r = await AiService(s.settings).askJson('''Disagreement: ${conflict!['topic_en']}
${pair[0].name}: ${conflict!['a']}
${pair[1].name}: ${conflict!['b']}
The learner tries to mediate: "${input.text.trim()}"
Evaluate the QUALITY of the solution (fair to both, clear, polite) — not the learner's opinion — and their English. Return ONLY JSON:
{"score":0-100,"a_reply":"${pair[0].name}'s reaction","b_reply":"${pair[1].name}'s reaction","feedback_ar":"two sentences in Modern Standard Arabic","better":"a model mediation in English","phrases":["useful mediation phrase"]}''');
      if (r is Map) {
        eval = r;
        s.addXp(5);
        s.logSkill('speak', (r['score'] as num?)?.round() ?? 50, 'conflict');
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        const Panel(color: MC.tealSoft, child: Tx('شخصيتان مختلفتان في الرأي. اقترح حلًا يرضي الطرفين بلغة مهذّبة؛ يُقيَّم الحل لا رأيك.')),
        const SizedBox(height: 8),
        GradientButton(label: busy && conflict == null ? 'لحظة…' : (conflict == null ? 'ابدأ' : 'خلاف آخر'), icon: Icons.balance_rounded, onPressed: busy ? null : _start),
        ErrorText(err),
        if (conflict != null) ...[
          const SizedBox(height: 8),
          En('${conflict!['topic_en']}', style: display(16)),
          Text('${conflict!['topic_ar'] ?? ''}', style: const TextStyle(color: MC.muted)),
          for (final (i, k) in const ['a', 'b'].indexed)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                AnimatedAvatar(emoji: pair[i].emoji, color: pair[i].color, size: 46),
                const SizedBox(width: 8),
                Expanded(
                  child: Panel(
                    padding: const EdgeInsets.all(10),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(pair[i].name, style: const TextStyle(fontWeight: FontWeight.w900)),
                      En('${conflict![k]}'),
                      if (eval != null) En('→ ${eval!['${k}_reply'] ?? ''}', style: const TextStyle(color: MC.violet, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ),
                IconButton(onPressed: () => Voice.I.sayWith('${conflict![k]}', tone: pair[i].pitch), icon: const Icon(Icons.volume_up_rounded, color: MC.teal)),
              ]),
            ),
          const SizedBox(height: 8),
          TextField(controller: input, maxLines: 3, textDirection: TextDirection.ltr, decoration: InputDecoration(labelText: tr('اقتراحك للحل بالإنجليزية'), border: const OutlineInputBorder())),
          const SizedBox(height: 8),
          FilledButton(onPressed: busy ? null : _judge, child: const Tx('احكم')),
          if (eval != null)
            Panel(
              color: MC.tealSoft,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Tx('جودة الحل: ${eval!['score']}%', style: display(18)),
                Text('${eval!['feedback_ar'] ?? ''}', style: const TextStyle(height: 1.6)),
                En('⭐ ${eval!['better'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
                for (final p in (eval!['phrases'] as List? ?? const [])) En('• $p'),
              ]),
            ),
        ],
      ]);
}

// ------------------------------------------------------------------ بين الثقافات
class CultureScreen extends StatefulWidget {
  const CultureScreen({super.key});
  @override
  State<CultureScreen> createState() => _CultureScreenState();
}

class _CultureScreenState extends State<CultureScreen> {
  static const topics = [
    ('👋', 'Greetings and personal space', 'التحية والمسافة الشخصية'),
    ('⏰', 'Punctuality and time', 'الالتزام بالمواعيد'),
    ('🗣️', 'Direct and indirect refusals', 'الرفض المباشر وغير المباشر'),
    ('🍽️', 'Invitations and hospitality', 'الدعوات والضيافة'),
    ('📧', 'Formal emails at work', 'الرسائل الرسمية في العمل'),
    ('🎁', 'Giving and receiving compliments', 'المجاملة وتلقّيها'),
    ('💬', 'Small talk topics', 'موضوعات الحديث العابر'),
  ];
  int sel = 0;
  bool busy = false;
  String err = '';
  Map? res;
  int? pick;

  Future<void> _load() async {
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
      res = null;
      pick = null;
    });
    try {
      final r = await AiService(s.settings).askJson('''Explain "${topics[sel].$2}" in English-speaking professional and social settings compared with common habits in Arab countries, for a learner at CEFR ${(s.profile?.level ?? 'b1').toUpperCase()}.
Be respectful and avoid stereotypes: describe tendencies, and say clearly that individuals and regions differ. Return ONLY JSON:
{"intro_ar":"two sentences","cases":[{"situation_en":"","polite_en":"a polite way to say it","note_ar":""}],"quiz":{"q":"English question","options":["a","b","c"],"answer":0,"why_ar":""}}''');
      if (r is Map) {
        res = r;
        s.addXp(2);
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = res?['quiz'] as Map?;
    return PageBody(children: [
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final (i, t) in topics.indexed) ChoiceChip(label: Tx('${t.$1} ${t.$3}'), selected: sel == i, onSelected: (_) => setState(() => sel = i)),
      ]),
      const SizedBox(height: 8),
      GradientButton(label: busy ? 'لحظة…' : 'اعرض المواقف', icon: Icons.public_rounded, onPressed: busy ? null : _load),
      ErrorText(err),
      if (res != null) ...[
        const SizedBox(height: 8),
        Text('${res!['intro_ar'] ?? ''}', style: const TextStyle(height: 1.6)),
        for (final c in (res!['cases'] as List? ?? const []).whereType<Map>())
          Panel(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              En('${c['situation_en']}', style: const TextStyle(fontWeight: FontWeight.w700)),
              Row(children: [Expanded(child: En('💬 ${c['polite_en']}', style: const TextStyle(color: MC.teal, fontWeight: FontWeight.w800))), SpeakButton('${c['polite_en']}')]),
              Text('${c['note_ar'] ?? ''}', style: const TextStyle(color: MC.muted)),
            ]),
          ),
        if (q != null)
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              En('${q['q']}', style: const TextStyle(fontWeight: FontWeight.w800)),
              for (final (k, o) in (q['options'] as List? ?? const []).indexed)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: pick == null ? null : (k == (q['answer'] as num?)?.toInt() ? MC.teal.withValues(alpha: 0.15) : (pick == k ? MC.coral.withValues(alpha: 0.12) : null)),
                    ),
                    onPressed: pick != null ? null : () => setState(() => pick = k),
                    child: En('$o'),
                  ),
                ),
              if (pick != null) Text('${q['why_ar'] ?? ''}', style: const TextStyle(color: MC.muted)),
            ]),
          ),
      ],
    ]);
  }
}
