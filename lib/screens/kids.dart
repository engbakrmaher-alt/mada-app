import 'dart:math';

import 'package:flutter/material.dart';

import '../ai.dart';
import '../characters.dart';
import '../prompts.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';
import 'kids_play.dart' show FunPark;
import 'community.dart';
import 'games.dart';
import 'review.dart';
import 'sounds.dart';

// =====================================================================
// 🧸 ركن الصغار (7.10 و9.3):
//   • واجهة مبسّطة وآمنة، ومحتوى مناسب للأطفال
//   • الذكاء الاصطناعي يلتزم قواعد محتوى الأطفال تلقائيًا
//   • منطقة وليّ الأمر محمية برمز
// =====================================================================

class KidWord {
  final String en, ar, emoji;
  const KidWord(this.en, this.ar, this.emoji);
}

const kidTopics = <String, (String, String, List<KidWord>)>{
  'animals': ('الحيوانات', '🐶', [
    KidWord('cat', 'قطة', '🐱'), KidWord('dog', 'كلب', '🐶'), KidWord('bird', 'طائر', '🐦'), KidWord('fish', 'سمكة', '🐟'),
    KidWord('horse', 'حصان', '🐴'), KidWord('cow', 'بقرة', '🐮'), KidWord('lion', 'أسد', '🦁'), KidWord('rabbit', 'أرنب', '🐰'),
  ]),
  'colors': ('الألوان', '🎨', [
    KidWord('red', 'أحمر', '🔴'), KidWord('blue', 'أزرق', '🔵'), KidWord('green', 'أخضر', '🟢'), KidWord('yellow', 'أصفر', '🟡'),
    KidWord('orange', 'برتقالي', '🟠'), KidWord('purple', 'بنفسجي', '🟣'), KidWord('black', 'أسود', '⚫'), KidWord('white', 'أبيض', '⚪'),
  ]),
  'numbers': ('الأرقام', '🔢', [
    KidWord('one', 'واحد', '1️⃣'), KidWord('two', 'اثنان', '2️⃣'), KidWord('three', 'ثلاثة', '3️⃣'), KidWord('four', 'أربعة', '4️⃣'),
    KidWord('five', 'خمسة', '5️⃣'), KidWord('six', 'ستة', '6️⃣'), KidWord('seven', 'سبعة', '7️⃣'), KidWord('ten', 'عشرة', '🔟'),
  ]),
  'family': ('العائلة', '👨‍👩‍👧', [
    KidWord('mother', 'أم', '👩'), KidWord('father', 'أب', '👨'), KidWord('sister', 'أخت', '👧'), KidWord('brother', 'أخ', '👦'),
    KidWord('baby', 'رضيع', '👶'), KidWord('grandma', 'جدة', '👵'), KidWord('grandpa', 'جد', '👴'), KidWord('family', 'عائلة', '👨‍👩‍👧‍👦'),
  ]),
  'food': ('الطعام', '🍎', [
    KidWord('apple', 'تفاحة', '🍎'), KidWord('banana', 'موزة', '🍌'), KidWord('bread', 'خبز', '🍞'), KidWord('milk', 'حليب', '🥛'),
    KidWord('egg', 'بيضة', '🥚'), KidWord('cheese', 'جبن', '🧀'), KidWord('water', 'ماء', '💧'), KidWord('cake', 'كعكة', '🍰'),
  ]),
  'body': ('جسمي', '🖐️', [
    KidWord('eye', 'عين', '👁️'), KidWord('ear', 'أذن', '👂'), KidWord('nose', 'أنف', '👃'), KidWord('mouth', 'فم', '👄'),
    KidWord('hand', 'يد', '✋'), KidWord('foot', 'قدم', '🦶'), KidWord('hair', 'شعر', '💇'), KidWord('tooth', 'سنّ', '🦷'),
  ]),
  'school': ('المدرسة', '🎒', [
    KidWord('book', 'كتاب', '📕'), KidWord('pen', 'قلم', '🖊️'), KidWord('bag', 'حقيبة', '🎒'), KidWord('teacher', 'معلّم', '🧑‍🏫'),
    KidWord('chair', 'كرسي', '🪑'), KidWord('ruler', 'مسطرة', '📏'), KidWord('clock', 'ساعة', '🕒'), KidWord('school', 'مدرسة', '🏫'),
  ]),
  'nature': ('الطبيعة', '🌳', [
    KidWord('sun', 'شمس', '☀️'), KidWord('moon', 'قمر', '🌙'), KidWord('star', 'نجمة', '⭐'), KidWord('tree', 'شجرة', '🌳'),
    KidWord('flower', 'زهرة', '🌸'), KidWord('rain', 'مطر', '🌧️'), KidWord('sea', 'بحر', '🌊'), KidWord('cloud', 'غيمة', '☁️'),
  ]),
};

const abc = [
  ('A', 'apple', '🍎'), ('B', 'ball', '⚽'), ('C', 'cat', '🐱'), ('D', 'dog', '🐶'), ('E', 'egg', '🥚'), ('F', 'fish', '🐟'),
  ('G', 'girl', '👧'), ('H', 'hat', '🎩'), ('I', 'ice cream', '🍦'), ('J', 'juice', '🧃'), ('K', 'kite', '🪁'), ('L', 'lion', '🦁'),
  ('M', 'moon', '🌙'), ('N', 'nose', '👃'), ('O', 'orange', '🍊'), ('P', 'pen', '🖊️'), ('Q', 'queen', '👸'), ('R', 'rabbit', '🐰'),
  ('S', 'sun', '☀️'), ('T', 'tree', '🌳'), ('U', 'umbrella', '☂️'), ('V', 'van', '🚐'), ('W', 'water', '💧'), ('X', 'box', '📦'),
  ('Y', 'yellow', '🟡'), ('Z', 'zebra', '🦓'),
];

/// يطلب رمز وليّ الأمر إن كان مضبوطًا. يرجع true إذا سُمح بالمتابعة.
Future<bool> askParentPin(BuildContext context) async {
  final s = AppScope.read(context);
  final pin = s.settings.parentPin.trim();
  if (pin.isEmpty) return true;
  final c = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.lock_person_rounded, color: MC.violet, size: 36),
      title: const Tx('منطقة وليّ الأمر'),
      content: TextField(
        controller: c,
        autofocus: true,
        obscureText: true,
        keyboardType: TextInputType.number,
        maxLength: 6,
        textAlign: TextAlign.center,
        decoration: const InputDecoration(hintText: 'الرمز'),
        onSubmitted: (_) => Navigator.pop(ctx, latinDigits(c.text.trim()) == pin),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Tx('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx, latinDigits(c.text.trim()) == pin), child: const Tx('دخول')),
      ],
    ),
  );
  c.dispose();
  if (ok != true && context.mounted) snack(context, 'الرمز غير صحيح');
  return ok == true;
}

/// واجهة الصغار الكاملة (تحلّ محل الواجهة العادية عند تفعيل وضع الصغار)
class KidsShell extends StatelessWidget {
  final VoidCallback onParent; // يفتح الإعدادات بعد التحقق
  final VoidCallback onUsers; // تبديل المتعلّم بعد التحقق
  const KidsShell({super.key, required this.onParent, required this.onUsers});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      backgroundColor: MC.bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Text('ركن الصغار ⭐ ${s.xp}', style: display(20, weight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'تبديل المتعلّم',
            onPressed: () async {
              if (await askParentPin(context)) onUsers();
            },
            icon: const Icon(Icons.switch_account_rounded),
          ),
          IconButton(
            tooltip: 'منطقة وليّ الأمر',
            onPressed: () async {
              if (await askParentPin(context)) onParent();
            },
            icon: const Icon(Icons.lock_person_rounded),
          ),
        ],
      ),
      body: const KidsScreen(),
    );
  }
}

class KidsScreen extends StatelessWidget {
  const KidsScreen({super.key});

  Widget _tile(BuildContext context, String emoji, String title, String sub, Color c, VoidCallback onTap) => Semantics(
        button: true,
        label: '$title. $sub',
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: c.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(28)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(emoji, style: const TextStyle(fontSize: 46)),
              const SizedBox(height: 6),
              Text(title, textAlign: TextAlign.center, style: display(17, weight: FontWeight.w800)),
              Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: MC.muted, fontSize: 12)),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final name = s.profile?.name.trim() ?? '';
    final tiles = [
      _tile(context, '🎡', 'مدينة الألعاب', '١٣ لعبة وألغاز وملصقات', MC.coral, () => openPage(context, 'مدينة الألعاب', const FunPark())),
      _tile(context, '🃏', 'بطاقات الكلمات', 'شاهد واسمع', MC.coral, () => openPage(context, 'بطاقات الكلمات', const _Topics(game: false))),
      _tile(context, '👂', 'اسمع واختر', 'لعبة الاستماع', MC.teal, () => openPage(context, 'اسمع واختر', const _Topics(game: true))),
      _tile(context, '🔤', 'الحروف ABC', 'من A إلى Z', MC.violet, () => openPage(context, 'الحروف', const _Abc())),
      _tile(context, '📖', 'قصة قصيرة', 'قصة جديدة كل مرة', MC.goldDeep, () => openPage(context, 'قصة قصيرة', const _KidStory())),
      _tile(context, '🔁', 'كلماتي', 'مراجعة ما تعلّمت', MC.mint, () => openPage(context, 'المراجعة', const ReviewScreen())),
      _tile(context, '🎮', 'ألعاب', 'رتّب وطابق', MC.peach, () => openPage(context, 'الألعاب', const GamesScreen())),
      _tile(context, '🗣️', 'أصوات الإنجليزية', 'استمع وقلّد', MC.sky, () => openPage(context, 'الأصوات', const SoundsScreen())),
      _tile(context, '👨‍👩‍👧', 'مجموعتي', 'مع المعلّم أو العائلة', MC.violet, () => openPage(context, 'مجموعتي', const CommunityScreen())),
    ];
    return PageBody(children: [
      Panel(
        gradient: MG.candy,
        child: Row(children: [
          const Rahhal(size: 96, showStar: false),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name.isEmpty ? 'أهلًا يا بطل! 👋' : 'أهلًا يا $name! 👋', style: display(22, weight: FontWeight.w800)),
              Text('معك ${s.xp} نجمة ⭐ · سلسلتك ${s.streak} يوم 🔥', style: const TextStyle(color: MC.body)),
            ]),
          ),
        ]),
      ),
      LayoutBuilder(builder: (context, c) {
        final cols = c.maxWidth > 700 ? 4 : (c.maxWidth > 440 ? 3 : 2);
        const gap = 12.0;
        final w = (c.maxWidth - (cols - 1) * gap) / cols;
        return Wrap(spacing: gap, runSpacing: gap, children: [for (final t in tiles) SizedBox(width: w, child: t)]);
      }),
    ]);
  }
}

// ------------------------------------------------------------ اختيار الموضوع
class _Topics extends StatelessWidget {
  final bool game;
  const _Topics({required this.game});
  @override
  Widget build(BuildContext context) => PageBody(children: [
        Text(game ? 'اختر موضوع اللعبة' : 'اختر موضوعًا', style: display(20, weight: FontWeight.w800)),
        const SizedBox(height: 12),
        Wrap(spacing: 12, runSpacing: 12, children: [
          for (final t in kidTopics.entries)
            InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () => openPage(context, t.value.$1, game ? _ListenPick(words: t.value.$3) : _Cards(words: t.value.$3)),
              child: Container(
                width: 140,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: MS.soft),
                child: Column(children: [
                  Text(t.value.$2, style: const TextStyle(fontSize: 40)),
                  Text(t.value.$1, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                ]),
              ),
            ),
        ]),
      ]);
}

// ------------------------------------------------------------ البطاقات
class _Cards extends StatefulWidget {
  final List<KidWord> words;
  const _Cards({required this.words});
  @override
  State<_Cards> createState() => _CardsState();
}

class _CardsState extends State<_Cards> {
  int i = 0;
  final seen = <int>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _say());
  }

  void _say() => Voice.I.say(widget.words[i].en, slow: true);

  void go(int d) {
    setState(() {
      seen.add(i);
      i = (i + d) % widget.words.length;
      if (i < 0) i += widget.words.length;
    });
    _say();
    if (seen.length == widget.words.length - 1 && d > 0) {
      final s = AppScope.read(context);
      s.addWords([for (final w in widget.words) Word(word: w.en, ar: w.ar, date: dayKey())]);
      s.addXp(5);
      snack(context, '⭐ أحسنت! حُفظت الكلمات في كلماتك');
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.words[i];
    return PageBody(children: [
      Center(child: Muted('${i + 1} / ${widget.words.length}')),
      const SizedBox(height: 10),
      GestureDetector(
        onTap: _say,
        onHorizontalDragEnd: (d) => go((d.primaryVelocity ?? 0) < 0 ? 1 : -1),
        child: Semantics(
          button: true,
          label: '${w.en}، ${w.ar}. اضغط للاستماع',
          excludeSemantics: true,
          child: Container(
            height: 320,
            decoration: BoxDecoration(gradient: MG.candy, borderRadius: BorderRadius.circular(36), boxShadow: MS.soft),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(w.emoji, style: const TextStyle(fontSize: 110)),
              Text(w.en, style: enText(44, weight: FontWeight.w800)),
              Text(w.ar, style: display(24, color: MC.body)),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 16),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton.filledTonal(tooltip: 'السابق', iconSize: 34, onPressed: () => go(-1), icon: const Icon(Icons.arrow_forward_rounded)),
        const SizedBox(width: 18),
        IconButton.filled(tooltip: 'استمع', iconSize: 40, onPressed: _say, icon: const Icon(Icons.volume_up_rounded)),
        const SizedBox(width: 18),
        IconButton.filledTonal(tooltip: 'التالي', iconSize: 34, onPressed: () => go(1), icon: const Icon(Icons.arrow_back_rounded)),
      ]),
    ]);
  }
}

// ------------------------------------------------------------ اسمع واختر
class _ListenPick extends StatefulWidget {
  final List<KidWord> words;
  const _ListenPick({required this.words});
  @override
  State<_ListenPick> createState() => _ListenPickState();
}

class _ListenPickState extends State<_ListenPick> {
  final _r = Random();
  late List<KidWord> opts;
  late KidWord target;
  int round = 0, right = 0;
  KidWord? picked;
  static const rounds = 8;

  @override
  void initState() {
    super.initState();
    _next();
  }

  void _next() {
    final l = List.of(widget.words)..shuffle(_r);
    opts = l.take(3).toList();
    target = opts[_r.nextInt(3)];
    picked = null;
    WidgetsBinding.instance.addPostFrameCallback((_) => Voice.I.say(target.en, slow: true));
  }

  void pick(KidWord w) {
    if (picked != null) return;
    setState(() {
      picked = w;
      if (w == target) right++;
    });
    Future.delayed(const Duration(milliseconds: 1100), () {
      if (!mounted) return;
      if (round + 1 >= rounds) {
        setState(() => round = rounds);
        final s = AppScope.read(context);
        s.addTest('kids', right / rounds * 100, {'listen': right / rounds * 100});
        s.addXp(right);
      } else {
        setState(() {
          round++;
          _next();
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (round >= rounds) {
      return PageBody(children: [
        const SizedBox(height: 30),
        Center(child: Text(right >= 6 ? '🏆' : '🌟', style: const TextStyle(fontSize: 90))),
        Center(child: Text('$right من $rounds', style: display(32, weight: FontWeight.w800))),
        Center(child: Text(right >= 6 ? 'رائع! أذن ذهبية!' : 'أحسنت! جرّب مرة أخرى لتجمع نجومًا أكثر.', style: const TextStyle(fontSize: 17))),
        const SizedBox(height: 20),
        GradientButton(
          label: 'العب مرة أخرى',
          icon: Icons.replay_rounded,
          onPressed: () => setState(() {
            round = 0;
            right = 0;
            _next();
          }),
        ),
      ]);
    }
    return PageBody(children: [
      Row(children: [
        Text('⭐ $right', style: display(20, weight: FontWeight.w800)),
        const Spacer(),
        Muted('${round + 1} / $rounds'),
      ]),
      const SizedBox(height: 14),
      Center(
        child: IconButton.filled(
          tooltip: 'استمع مرة أخرى',
          iconSize: 60,
          onPressed: () => Voice.I.say(target.en, slow: true),
          icon: const Icon(Icons.volume_up_rounded),
        ),
      ),
      const SizedBox(height: 8),
      const Center(child: Tx('ماذا سمعت؟ اضغط الصورة الصحيحة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
      const SizedBox(height: 18),
      Row(children: [
        for (final w in opts)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Semantics(
                button: true,
                label: w.ar,
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(26),
                  onTap: () => pick(w),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    height: 150,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: picked == null ? Colors.white : (w == target ? MC.mintSoft : (w == picked ? MC.coralSoft : Colors.white)),
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: MS.soft,
                      border: Border.all(color: picked != null && w == target ? MC.ok : Colors.transparent, width: 3),
                    ),
                    child: Text(w.emoji, style: const TextStyle(fontSize: 64)),
                  ),
                ),
              ),
            ),
          ),
      ]),
      if (picked != null)
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Center(child: Text(picked == target ? '👏 صحيح! ${target.en}' : 'إنها ${target.emoji} ${target.en}', style: display(20))),
        ),
    ]);
  }
}

// ------------------------------------------------------------ الحروف
class _Abc extends StatelessWidget {
  const _Abc();
  @override
  Widget build(BuildContext context) => PageBody(children: [
        const Muted('اضغط الحرف لتسمعه مع كلمته.'),
        const SizedBox(height: 10),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final a in abc)
            Semantics(
              button: true,
              label: '${a.$1}، ${a.$2}',
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => Voice.I.say('${a.$1}. ${a.$2}', slow: true),
                child: Container(
                  width: 96,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: MS.soft),
                  child: Column(children: [
                    Text('${a.$1}${a.$1.toLowerCase()}', style: enText(28, weight: FontWeight.w800, color: MC.violet)),
                    Text(a.$3, style: const TextStyle(fontSize: 30)),
                    Text(a.$2, style: enText(13, color: MC.muted)),
                  ]),
                ),
              ),
            ),
        ]),
      ]);
}

// ------------------------------------------------------------ قصة قصيرة بالذكاء الاصطناعي
class _KidStory extends StatefulWidget {
  const _KidStory();
  @override
  State<_KidStory> createState() => _KidStoryState();
}

class _KidStoryState extends State<_KidStory> {
  static const themes = [('a cat who loves to paint', '🐱 قطة ترسم'), ('a day at the beach', '🏖️ يوم على الشاطئ'), ('a birthday party', '🎂 عيد ميلاد'),
    ('a little robot helper', '🤖 روبوت صغير'), ('planting a garden', '🌱 حديقة صغيرة'), ('a trip to the zoo', '🦒 حديقة الحيوان')];
  Map? story;
  bool busy = false;
  String err = '';
  int? picked;

  Future<void> load(String theme) async {
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
      picked = null;
    });
    try {
      final r = await AiService(s.settings).askJson(Prompts.kidStory(theme), quick: true);
      if (r is! Map || r['lines'] is! List) throw AiError('لم تصل القصة. حاول مرة أخرى.');
      setState(() => story = r);
    } catch (e) {
      setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lines = ((story?['lines'] as List?) ?? []).whereType<Map>().toList();
    final words = ((story?['words'] as List?) ?? []).whereType<Map>().toList();
    final q = (story?['q'] as Map?) ?? {};
    final opts = ((q['options'] as List?) ?? []).map((e) => '$e').toList();
    final ans = int.tryParse('${q['answer']}') ?? 0;
    return PageBody(children: [
      const Tx('اختر قصة:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final t in themes) ActionChip(label: Text(t.$2), onPressed: busy ? null : () => load(t.$1)),
      ]),
      if (busy) const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator())),
      ErrorText(err),
      if (story != null && !busy) ...[
        const SizedBox(height: 14),
        Text('${story!['title_ar'] ?? ''}', style: display(22, weight: FontWeight.w800)),
        Directionality(textDirection: TextDirection.ltr, child: Text('${story!['title'] ?? ''}', style: enText(15, color: MC.muted))),
        const SizedBox(height: 10),
        for (final l in lines)
          Panel(
            padding: const EdgeInsets.all(12),
            child: InkWell(
              onTap: () => Voice.I.say('${l['en']}', slow: true),
              child: Row(children: [
                Text('${l['emoji'] ?? ''}', style: const TextStyle(fontSize: 34)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Directionality(textDirection: TextDirection.ltr, child: Text('${l['en'] ?? ''}', style: enText(18, weight: FontWeight.w700))),
                    Text('${l['ar'] ?? ''}', style: const TextStyle(color: MC.muted)),
                  ]),
                ),
                const Icon(Icons.volume_up_rounded, color: MC.teal),
              ]),
            ),
          ),
        if (words.isNotEmpty) ...[
          const SectionTitle('كلمات القصة'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final w in words) ActionChip(label: Text('${w['emoji'] ?? ''} ${w['en']} · ${w['ar']}'), onPressed: () => Voice.I.say('${w['en']}', slow: true)),
          ]),
        ],
        if (opts.isNotEmpty) ...[
          const SectionTitle('سؤال سهل'),
          Directionality(textDirection: TextDirection.ltr, child: Text('${q['q'] ?? ''}', style: enText(18, weight: FontWeight.w700))),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final (k, o) in opts.indexed)
              ChoiceChip(
                label: Text(o, style: enText(16)),
                selected: picked == k,
                selectedColor: k == ans ? MC.mintSoft : MC.coralSoft,
                onSelected: picked != null
                    ? null
                    : (_) {
                        setState(() => picked = k);
                        if (k == ans) {
                          AppScope.read(context).addXp(3);
                          snack(context, '⭐ إجابة صحيحة!');
                        }
                      },
              ),
          ]),
        ],
      ],
    ]);
  }
}
