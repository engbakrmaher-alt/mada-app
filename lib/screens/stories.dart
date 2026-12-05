import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ai.dart';
import '../characters.dart';
import '../prompts.dart';
import '../state.dart';
import '../stories_data.dart';
import '../theme.dart';
import '../widgets.dart';
import '../video_stories.dart';
import 'story_cinema.dart';
import 'video_story.dart';
import 'story_reader.dart';

/// مكتبة القصص
class StoriesScreen extends StatefulWidget {
  const StoriesScreen({super.key});
  @override
  State<StoriesScreen> createState() => _StoriesScreenState();
}

class _StoriesScreenState extends State<StoriesScreen> {
  String cat = 'all';
  String flv = 'all'; // فرز الأفلام حسب المستوى
  String fdur = 'all'; // وحسب المدة: short | long
  bool making = false;
  String err = '';

  Future<void> makeStory() async {
    final s = AppScope.read(context);
    final category = cat == 'all' ? (categoriesAr.keys.toList()..shuffle()).first : cat;
    setState(() {
      making = true;
      err = '';
    });
    try {
      final r = await AiService(s.settings).askJson(Prompts.story(s.profile ?? Profile(), category));
      if (r is! Map || r['paragraphs'] is! List) throw AiError('لم تصل القصة كاملة. حاول مرة أخرى.');
      final story = Map<String, dynamic>.from(r);
      story['id'] = 'ai_${DateTime.now().millisecondsSinceEpoch}';
      story['category'] = category;
      story['level'] = (s.profile ?? Profile()).level.toUpperCase();
      story['minutes'] = 4;
      s.addStory(story);
      if (mounted) openStory(story);
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => making = false);
    }
  }

  /// يفتح القصة كفيلم كرتوني، ومنه يمكن الانتقال إلى القراءة والأسئلة
  void openStory(Map<String, dynamic> story) => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (ctx) => StoryCinemaScreen(
            story: story,
            onRead: () => Navigator.of(ctx).pushReplacement(MaterialPageRoute(builder: (_) => StoryReaderScreen(story: story))),
          ),
        ),
      );

  void openRead(Map<String, dynamic> story) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => StoryReaderScreen(story: story)));

  Widget _filmChip(String t, bool on, VoidCallback tap) => InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: tap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: on ? const Color(0xFFFF9A44) : Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: on ? const Color(0xFFFF9A44) : Colors.white24),
          ),
          child: Text(t, style: TextStyle(color: on ? Colors.white : Colors.white70, fontSize: 12.5, fontWeight: FontWeight.w600)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    // الفصل الثاني من «النجم الضائع» يُفتح من نهاية الفصل الأول، فلا نكرره في المكتبة
    final shelf = builtInStories.where((x) => x['id'] != 'lost_star_2').toList();
    final all = [...s.myStories, ...shelf];
    final list = cat == 'all' ? all : all.where((x) => x['category'] == cat).toList();
    final featured = shelf.firstWhere((x) => !s.doneStories.contains(x['id']), orElse: () => shelf.first);

    return PageBody(padding: const EdgeInsets.fromLTRB(18, 8, 18, 40), children: [
      _Hero(onWatch: () => openStory(featured), story: featured),
      const SizedBox(height: 18),
      // أفلام قصيرة بقصص تعليمية
      Container(
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 18),
        decoration: BoxDecoration(color: _Dark.bg, borderRadius: BorderRadius.circular(28)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Icon(Icons.movie_filter_rounded, color: Color(0xFFFF9A44)),
            const SizedBox(width: 8),
            Expanded(child: Tx('أفلام قصيرة', style: display(19, color: Colors.white))),
            Text('${videoStories.length} ${videoStories.length > 10 ? 'فيلمًا' : 'أفلام'}', style: const TextStyle(color: MC.rim, fontSize: 12.5)),
          ]),
          const Tx('أفلام رسوم متحركة حقيقية، يحكيها الراوي بالإنجليزية مع ترجمة كلمة بكلمة.',
              style: TextStyle(color: MC.rim, fontSize: 12.5)),
          const SizedBox(height: 12),
          // فرز الأفلام حسب المستوى والمدة
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final o in const [('all', 'كل المستويات'), ('A2', 'A2'), ('B1', 'B1')])
              _filmChip(o.$2, flv == o.$1, () => setState(() => flv = o.$1)),
            const SizedBox(width: 6),
            for (final o in const [('all', 'كل المدد'), ('short', '٣ دقائق أو أقل'), ('long', 'أطول من ٣ دقائق')])
              _filmChip(o.$2, fdur == o.$1, () => setState(() => fdur = o.$1)),
          ]),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, c) {
            final cols = c.maxWidth >= 900 ? 3 : (c.maxWidth >= 520 ? 2 : 1);
            const gap = 14.0;
            final w = (c.maxWidth - (cols - 1) * gap) / cols;
            final films = videoStories
                .where((f) => flv == 'all' || f.level == flv)
                .where((f) => fdur == 'all' || (fdur == 'short' ? f.minutes <= 3 : f.minutes > 3))
                .toList();
            if (films.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(12),
                child: Tx('لا توجد أفلام بهذا الفرز.', textAlign: TextAlign.center, style: TextStyle(color: MC.rim)),
              );
            }
            return Wrap(spacing: gap, runSpacing: gap, children: [
              for (final f in films)
                SizedBox(
                  width: w,
                  child: Material(
                    color: _Dark.card,
                    borderRadius: BorderRadius.circular(22),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => VideoStoryScreen(story: f))),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        AspectRatio(
                          aspectRatio: 16 / 9,
                          child: Stack(fit: StackFit.expand, children: [
                            KeepColors(child: Image.asset(f.cover, fit: BoxFit.cover)),
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Color(0x00000000), Color(0xCC1D2447)],
                                  stops: [0.5, 1],
                                ),
                              ),
                            ),
                            Center(
                              child: Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFF5B6CF0).withValues(alpha: 0.92),
                                  boxShadow: const [BoxShadow(color: Color(0x665B6CF0), blurRadius: 18)],
                                ),
                                child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 34),
                              ),
                            ),
                            Positioned(
                              top: 10,
                              right: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(99)),
                                child: Text('${f.level} · ${f.minutes} د', style: const TextStyle(color: Colors.white, fontSize: 11)),
                              ),
                            ),
                          ]),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(f.title, textDirection: TextDirection.ltr, style: enText(16, color: Colors.white, weight: FontWeight.w700)),
                            Text(f.titleAr, style: const TextStyle(color: MC.goldLight, fontSize: 12.5)),
                            const SizedBox(height: 6),
                            Text(f.desc, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12.5, height: 1.5)),
                            const SizedBox(height: 8),
                            Row(children: [
                              const Icon(Icons.movie_creation_outlined, size: 13, color: MC.rim),
                              const SizedBox(width: 4),
                              Expanded(child: Text(f.credit, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: MC.rim, fontSize: 11))),
                            ]),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                ),
            ]);
          }),
        ]),
      ),
      // المكتبة بطابع داكن سينمائي
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: _Dark.bg, borderRadius: BorderRadius.circular(28)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Tx('مكتبة القصص', style: display(19, color: Colors.white))),
            Text('${list.length} قصة', style: const TextStyle(color: MC.rim, fontSize: 12.5)),
          ]),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final e in [('all', 'الكل'), for (final c in categoriesAr.entries) (c.key, c.value)])
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(99),
                    onTap: () => setState(() => cat = e.$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: cat == e.$1 ? _Dark.grad : null,
                        color: cat == e.$1 ? null : _Dark.card,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(e.$2, style: TextStyle(color: cat == e.$1 ? Colors.white : MC.rim, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, c) {
            final cols = c.maxWidth >= 900 ? 3 : (c.maxWidth >= 560 ? 2 : 1);
            const gap = 14.0;
            final w = (c.maxWidth - (cols - 1) * gap) / cols;
            return Wrap(spacing: gap, runSpacing: gap, children: [
              for (final st in list)
                SizedBox(
                  width: w,
                  child: _StoryCard(
                    story: st,
                    done: s.doneStories.contains(st['id']),
                    onWatch: () => openStory(st),
                    onRead: () => openRead(st),
                  ),
                ),
            ]);
          }),
          const SizedBox(height: 16),
          GradientButton(
            label: making ? 'سُهيل يكتب قصتك…' : 'اصنع قصة جديدة بالذكاء الاصطناعي',
            icon: Icons.auto_awesome,
            gradient: _Dark.grad,
            busy: making,
            onPressed: makeStory,
          ),
          if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err, style: const TextStyle(color: MC.coralLight))),
        ]),
      ),
    ]);
  }
}

/// ألوان «عالم القصص»
class _Dark {
  static const bg = Color(0xFF12172E);
  static const card = Color(0xFF1D2447);
  static const grad = LinearGradient(colors: [Color(0xFFFF9A44), Color(0xFFB35CE0), Color(0xFF6A5CF0)]);
}

/// الواجهة الترحيبية: تدرّج برتقالي بنفسجي مع الشخصيات
class _Hero extends StatelessWidget {
  final VoidCallback onWatch;
  final Map<String, dynamic> story;
  const _Hero({required this.onWatch, required this.story});

  @override
  Widget build(BuildContext context) => Container(
        height: 250,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFF9A44), Color(0xFFE0679A), Color(0xFF6A5CF0)],
          ),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [BoxShadow(color: const Color(0xFF6A5CF0).withValues(alpha: 0.35), blurRadius: 26, offset: const Offset(0, 12))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          // زخارف
          Positioned(left: -20, bottom: -20, child: Icon(Icons.menu_book_rounded, size: 130, color: Colors.white.withValues(alpha: 0.12))),
          Positioned(right: 160, top: -16, child: Icon(Icons.auto_stories_rounded, size: 90, color: Colors.white.withValues(alpha: 0.1))),
          const Positioned(left: 18, bottom: 16, child: Rahhal(size: 96, showStar: false, talking: true)),
          const Positioned(left: 110, top: 18, child: Sohail(size: 70)),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Directionality(
                textDirection: TextDirection.ltr,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text('Learn English\nthrough stories',
                      textAlign: TextAlign.right,
                      style: enText(26, color: Colors.white, weight: FontWeight.w800, height: 1.15)),
                ),
              ),
              const SizedBox(height: 6),
              const Tx('قصص مرسومة متحركة، بصوت الراوي وترجمة كلمة بكلمة',
                  style: TextStyle(color: Colors.white, fontSize: 13.5, height: 1.5)),
              const Spacer(),
              GestureDetector(
                onTap: onWatch,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(8, 8, 18, 8),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: _Dark.grad),
                      child: const Icon(Icons.play_arrow_rounded, color: Colors.white),
                    ),
                    const SizedBox(width: 8),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Tx('شاهد فيلم اليوم', style: TextStyle(color: MC.ink, fontWeight: FontWeight.w800)),
                      Text('${story['title']}', textDirection: TextDirection.ltr, style: const TextStyle(color: MC.muted, fontSize: 11.5)),
                    ]),
                  ]),
                ),
              ),
            ]),
          ),
        ]),
      );
}

/// بطاقة قصة داكنة: غلاف متحرك، شارة «مكتملة»، ومقتطف، وأزرار فيلم/قراءة
class _StoryCard extends StatelessWidget {
  final Map<String, dynamic> story;
  final bool done;
  final VoidCallback onWatch, onRead;
  const _StoryCard({required this.story, required this.done, required this.onWatch, required this.onRead});

  @override
  Widget build(BuildContext context) {
    final first = ((story['paragraphs'] as List?) ?? []).map((e) => '$e').firstOrNull ?? '';
    return Material(
      color: _Dark.card,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onWatch,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            height: 150,
            child: Stack(fit: StackFit.expand, children: [
              StoryCover(category: '${story['category']}', compact: true),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0xEE1D2447)],
                    stops: [0.45, 1],
                  ),
                ),
              ),
              Center(
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF5B6CF0).withValues(alpha: 0.9),
                    boxShadow: const [BoxShadow(color: Color(0x665B6CF0), blurRadius: 18)],
                  ),
                  child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 32),
                ),
              ),
              Positioned(
                top: 10,
                left: 10,
                child: Row(children: [
                  if (done)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(color: MC.mint, borderRadius: BorderRadius.circular(99)),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.check_circle_rounded, size: 14, color: Colors.white),
                        SizedBox(width: 4),
                        Text('Completed', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                      ]),
                    ),
                ]),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(99)),
                  child: Text('${story['level'] ?? ''} · ${categoriesAr[story['category']] ?? ''}',
                      style: const TextStyle(color: Colors.white, fontSize: 11)),
                ),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${story['title']}',
                  textDirection: TextDirection.ltr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: enText(16, color: Colors.white, weight: FontWeight.w700)),
              Text('${story['title_ar'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: MC.rim, fontSize: 12)),
              Container(width: 36, height: 2, margin: const EdgeInsets.symmetric(vertical: 8), color: const Color(0xFF5B6CF0)),
              Text(first,
                  textDirection: TextDirection.ltr,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.45), fontSize: 12.5, height: 1.5)),
              const SizedBox(height: 10),
              Row(children: [
                _chip(Icons.smart_display_rounded, 'فيلم', const Color(0xFFE5484D), onWatch),
                const SizedBox(width: 6),
                _chip(Icons.menu_book_rounded, 'قراءة', const Color(0xFFF5A524), onRead),
                const SizedBox(width: 6),
                _chip(Icons.volume_up_rounded, '${story['minutes'] ?? 5} د', const Color(0xFF3B82F6), onWatch),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _chip(IconData i, String t, Color c, VoidCallback on) => InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: on,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(color: c.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(99)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(i, size: 14, color: c),
            const SizedBox(width: 4),
            Text(t, style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w700)),
          ]),
        ),
      );
}

/// غلاف متحرك لكل نوع من القصص.
class StoryCover extends StatefulWidget {
  final String category;
  final bool compact;
  const StoryCover({super.key, required this.category, this.compact = false});
  @override
  State<StoryCover> createState() => _StoryCoverState();
}

class _StoryCoverState extends State<StoryCover> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        builder: (context, _) => CustomPaint(painter: _CoverPainter(widget.category, c.value, widget.compact)),
      );
}

class _CoverPainter extends CustomPainter {
  final String cat;
  final double t;
  final bool compact;
  _CoverPainter(this.cat, this.t, this.compact);

  void _bg(Canvas c, Size s, List<Color> colors) {
    final r = Offset.zero & s;
    c.drawRect(r, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors).createShader(r));
  }

  void _star(Canvas c, Offset o, double r, Paint p) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * 0.45;
      final a = -math.pi / 2 + i * math.pi / 5;
      final pt = o + Offset(math.cos(a) * rad, math.sin(a) * rad);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    c.drawPath(path..close(), p);
  }

  void _gear(Canvas c, Offset o, double r, double angle, Color color) {
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(angle);
    final p = Paint()..color = color;
    for (var i = 0; i < 8; i++) {
      c.save();
      c.rotate(i * math.pi / 4);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -r), width: r * 0.42, height: r * 0.5), const Radius.circular(2)), p);
      c.restore();
    }
    c.drawCircle(Offset.zero, r * 0.9, p);
    c.drawCircle(Offset.zero, r * 0.38, Paint()..color = const Color(0xFF12707A));
    c.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final wave = 0.5 + 0.5 * math.sin(2 * math.pi * t * 3);
    switch (cat) {
      case 'work':
        _bg(canvas, size, const [Color(0xFF12707A), Color(0xFF0E5A63)]);
        _gear(canvas, Offset(w * 0.38, h * 0.55), h * 0.24, 2 * math.pi * t, const Color(0xFF2F9E8F));
        _gear(canvas, Offset(w * 0.62, h * 0.38), h * 0.15, -2 * math.pi * t * 1.5, MC.goldLight);
      case 'travel':
        _bg(canvas, size, const [Color(0xFF7EC8F0), Color(0xFFFBE3B0)]);
        final cloud = Paint()..color = Colors.white.withValues(alpha: 0.85);
        canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.25, h * 0.32), width: w * 0.22, height: h * 0.14), cloud);
        canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.72, h * 0.68), width: w * 0.28, height: h * 0.16), cloud);
        final x = -0.2 * w + 1.4 * w * t;
        final y = h * 0.62 - h * 0.35 * t;
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(-0.25);
        final body = Paint()..color = Colors.white;
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-h * 0.2, -h * 0.035, h * 0.4, h * 0.07), Radius.circular(h)), body);
        final wing = Paint()..color = MC.coral;
        canvas.drawPath(
            Path()
              ..moveTo(-h * 0.02, 0)
              ..lineTo(-h * 0.1, -h * 0.16)
              ..lineTo(-h * 0.04, -h * 0.16)
              ..lineTo(h * 0.06, 0)
              ..close(),
            wing);
        canvas.drawPath(
            Path()
              ..moveTo(-h * 0.02, 0)
              ..lineTo(-h * 0.1, h * 0.16)
              ..lineTo(-h * 0.04, h * 0.16)
              ..lineTo(h * 0.06, 0)
              ..close(),
            wing);
        canvas.restore();
      case 'food':
        _bg(canvas, size, const [MC.coralLight, MC.coral]);
        final pot = Paint()..color = MC.deep;
        canvas.drawPath(
            Path()
              ..moveTo(w * 0.32, h * 0.56)
              ..lineTo(w * 0.68, h * 0.56)
              ..lineTo(w * 0.64, h * 0.88)
              ..quadraticBezierTo(w * 0.5, h * 0.95, w * 0.36, h * 0.88)
              ..close(),
            pot);
        canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.29, h * 0.5, w * 0.42, h * 0.08), const Radius.circular(6)),
            Paint()..color = MC.teal);
        for (var k = 0; k < 3; k++) {
          final p = (t * 3 + k / 3) % 1;
          final steam = Paint()
            ..color = Colors.white.withValues(alpha: (1 - p) * 0.9)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round;
          final bx = w * (0.42 + k * 0.08), by = h * 0.46 - p * h * 0.3;
          canvas.drawPath(
              Path()
                ..moveTo(bx, by)
                ..quadraticBezierTo(bx - 6, by - 8, bx, by - 16)
                ..quadraticBezierTo(bx + 6, by - 24, bx, by - 32),
              steam);
        }
      case 'mystery':
        _bg(canvas, size, const [MC.plum, Color(0xFF3B2F6E)]);
        canvas.drawCircle(Offset(w / 2, h * 0.5), h * (0.3 + 0.08 * wave), Paint()..color = MC.violet.withValues(alpha: 0.35));
        final screen = Rect.fromCenter(center: Offset(w / 2, h * 0.46), width: h * 0.62, height: h * 0.4);
        canvas.drawRRect(RRect.fromRectAndRadius(screen, const Radius.circular(4)), Paint()..color = MC.night);
        canvas.drawRRect(RRect.fromRectAndRadius(screen, const Radius.circular(4)),
            Paint()
              ..color = const Color(0xFF9C88E0)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2);
        canvas.drawRect(Rect.fromCenter(center: Offset(w / 2, h * 0.7), width: h * 0.8, height: h * 0.05), Paint()..color = const Color(0xFF9C88E0));
        final env = Rect.fromCenter(center: screen.center, width: h * 0.26, height: h * 0.18);
        canvas.drawRect(env, Paint()..color = MC.goldLight.withValues(alpha: 0.3 + 0.7 * wave));
        canvas.drawPath(
            Path()
              ..moveTo(env.left, env.top)
              ..lineTo(env.center.dx, env.center.dy)
              ..lineTo(env.right, env.top),
            Paint()
              ..color = MC.night
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2);
      default:
        _bg(canvas, size, const [MC.night, Color(0xFF173B5C), MC.teal]);
        final rnd = math.Random(7);
        for (var k = 0; k < (compact ? 10 : 22); k++) {
          final a = 0.2 + 0.8 * (0.5 + 0.5 * math.sin(2 * math.pi * (t * 2 + k / 7)));
          canvas.drawCircle(Offset(rnd.nextDouble() * w, rnd.nextDouble() * h * 0.6), 0.8 + rnd.nextDouble(),
              Paint()..color = Colors.white.withValues(alpha: a));
        }
        final moon = Offset(w * 0.86, h * 0.2);
        canvas.drawCircle(moon, h * 0.09, Paint()..color = MC.goldLight);
        canvas.drawCircle(moon + Offset(-h * 0.04, -h * 0.02), h * 0.08, Paint()..color = MC.night);
        final p = (t * 1.5) % 1;
        if (p < 0.6) {
          final k = p / 0.6;
          final pos = Offset(w * (0.1 + 0.45 * k), h * (0.05 + 0.4 * k));
          canvas.drawLine(
              pos - Offset(w * 0.12, h * 0.1),
              pos,
              Paint()
                ..shader = LinearGradient(colors: [MC.goldLight.withValues(alpha: 0), MC.goldLight])
                    .createShader(Rect.fromPoints(pos - Offset(w * 0.12, h * 0.1), pos))
                ..strokeWidth = 3
                ..strokeCap = StrokeCap.round);
          _star(canvas, pos, h * 0.05, Paint()..color = const Color(0xFFFBE3B0));
        }
        final city = Paint()..color = const Color(0xFF081120);
        final base = h * 0.78;
        final sky = Path()..moveTo(0, h);
        sky.lineTo(0, base);
        final blocks = [0.08, 0.14, 0.22, 0.3, 0.38, 0.5, 0.58, 0.66, 0.78, 0.86, 1.0];
        var prev = 0.0;
        for (var k = 0; k < blocks.length; k++) {
          final top = base - h * (k.isEven ? 0.08 : 0.16) - (k == 4 || k == 8 ? h * 0.12 : 0);
          sky.lineTo(prev * w, top);
          sky.lineTo(blocks[k] * w, top);
          prev = blocks[k];
        }
        sky.lineTo(w, h);
        canvas.drawPath(sky..close(), city);
        final win = Paint()..color = MC.goldLight.withValues(alpha: 0.9);
        for (final x in [0.12, 0.34, 0.55, 0.8]) {
          canvas.drawRect(Rect.fromLTWH(w * x, base + h * 0.04, 4, 6), win);
        }
    }
  }

  @override
  bool shouldRepaint(_CoverPainter old) => old.t != t || old.cat != cat;
}
