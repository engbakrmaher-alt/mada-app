import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;

import 'i18n.dart';
import 'section_art.dart';

export 'i18n.dart';
export 'section_art.dart';
import 'state.dart';
import 'theme.dart';
import 'usage.dart';
import 'voice.dart';

/// صفحة بعرض مناسب للهاتف والحاسوب.
class PageBody extends StatelessWidget {
  final List<Widget> children;
  final ScrollController? controller;
  final EdgeInsets padding;
  const PageBody({super.key, required this.children, this.controller, this.padding = const EdgeInsets.fromLTRB(18, 18, 18, 48)});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        // على الشاشات العريضة: هامش جانبي أوسع قليلًا، والمحتوى يملأ العرض كله
        final side = c.maxWidth >= 1400 ? 32.0 : c.maxWidth >= 900 ? 24.0 : padding.left;
        return ListView(
          controller: controller,
          padding: EdgeInsets.fromLTRB(side, padding.top, side, padding.bottom),
          children: children,
        );
      });
}

/// بطاقة بيضاء بظل ناعم، أو بتدرّج لوني.
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Gradient? gradient;
  final Color? color;
  final double radius;
  const Panel(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(18),
      this.gradient,
      this.color,
      this.radius = AppSizes.radius});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: padding,
        decoration: BoxDecoration(
          color: gradient == null ? (color ?? Colors.white) : null,
          gradient: gradient,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: MS.soft,
        ),
        child: child,
      );
}

class H1 extends StatelessWidget {
  final String text;
  final Color? color;
  const H1(this.text, {super.key, this.color});
  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(tr(text), style: display(26, color: color ?? MC.ink, height: 1.3)));
}

class H2 extends StatelessWidget {
  final String text;
  final Color? color;
  const H2(this.text, {super.key, this.color});
  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(tr(text), style: display(17, color: color ?? MC.ink, height: 1.4)));
}

class Muted extends StatelessWidget {
  final String text;
  final double size;
  final Color? color;
  const Muted(this.text, {super.key, this.size = 14, this.color});
  @override
  Widget build(BuildContext context) => Text(tr(text), style: TextStyle(color: color ?? MC.muted, fontSize: size, height: 1.6));
}

/// نص إنجليزي (من اليسار إلى اليمين) داخل واجهة عربية.
class En extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign textAlign;
  const En(this.text, {super.key, this.style, this.textAlign = TextAlign.left});
  @override
  Widget build(BuildContext context) {
    final st = enText(16, weight: FontWeight.w400).merge(style);
    // داخل زر أو بطاقة قابلة للضغط: نص عادي حتى لا «يبتلع» النص الضغطة
    // (كان النص القابل للتحديد يغطي الزر كله فلا تُسجَّل الإجابة)
    final inTappable = context.findAncestorWidgetOfExactType<InkWell>() != null;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        width: inTappable ? null : double.infinity,
        child: inTappable ? Text(text, style: st, textAlign: textAlign) : SelectableText(text, style: st, textAlign: textAlign),
      ),
    );
  }
}

class ErrorText extends StatelessWidget {
  final String text;
  const ErrorText(this.text, {super.key});
  @override
  Widget build(BuildContext context) => text.isEmpty
      ? const SizedBox.shrink()
      : Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: MC.coralSoft, borderRadius: BorderRadius.circular(12)),
          child: Text(tr(text), style: const TextStyle(color: MC.bad, fontSize: 14)),
        );
}

/// زر بتدرّج لوني
class GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Gradient gradient;
  final Color textColor;
  final IconData? icon;
  final bool busy;
  final double height;
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.gradient = MG.ocean,
    this.textColor = Colors.white,
    this.icon,
    this.busy = false,
    this.height = 52,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    return Opacity(
      opacity: enabled ? 1 : 0.6,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          height: height,
          decoration: BoxDecoration(gradient: gradient, borderRadius: BorderRadius.circular(16)),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: enabled ? onPressed : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                if (busy)
                  SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: textColor))
                else if (icon != null)
                  Icon(icon, color: textColor, size: 20),
                if (busy || icon != null) const SizedBox(width: 8),
                Flexible(
                  child: Text(tr(label),
                      overflow: TextOverflow.ellipsis,
                      style: display(15, color: textColor, weight: FontWeight.w700)),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// شارة صغيرة
class Pill extends StatelessWidget {
  final String text;
  final Color bg, fg;
  final IconData? icon;
  const Pill(this.text, {super.key, this.bg = MC.tealSoft, this.fg = MC.teal, this.icon});
  @override
  Widget build(BuildContext context) => Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 15, color: fg), const SizedBox(width: 5)],
          Text(tr(text), style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w600)),
        ]),
      );
}

class SpeakButton extends StatelessWidget {
  final String text;
  final Color color;
  final Color bg;
  const SpeakButton(this.text, {super.key, this.color = MC.teal, this.bg = MC.tealSoft});
  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'استمع',
        style: IconButton.styleFrom(backgroundColor: bg),
        icon: Icon(Icons.volume_up_rounded, color: color),
        onPressed: () => Voice.I.say(text),
      );
}

class WordTile extends StatelessWidget {
  final Word w;
  final VoidCallback? onDelete;
  const WordTile(this.w, {super.key, this.onDelete});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: MC.line))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: SizedBox(width: double.infinity, child: Text(w.word, style: enText(22, weight: FontWeight.w600))),
                ),
                Muted(w.tip.isEmpty ? w.ar : '${w.ar} · ${w.tip}'),
              ]),
            ),
            SpeakButton('${w.word}. ${w.example}'),
            if (onDelete != null) IconButton(tooltip: 'حذف', icon: const Icon(Icons.close, color: MC.muted), onPressed: onDelete),
          ]),
          if (w.example.isNotEmpty) ...[
            const SizedBox(height: 6),
            En(w.example, style: const TextStyle(fontSize: 15)),
            Muted(w.exampleAr),
          ],
        ]),
      );
}

/// اختيار واحد من مجموعة (أقراص)
class Choice<T> extends StatelessWidget {
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;
  const Choice({super.key, required this.options, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => Wrap(spacing: 10, runSpacing: 10, children: [
        for (final o in options)
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => onChanged(o.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                decoration: BoxDecoration(
                  gradient: o.$1 == value ? MG.ocean : null,
                  color: o.$1 == value ? null : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: o.$1 == value ? Colors.transparent : MC.line, width: 1.2),
                  boxShadow: o.$1 == value
                      ? [BoxShadow(color: MC.teal.withValues(alpha: 0.25), blurRadius: 12, offset: const Offset(0, 4))]
                      : null,
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (o.$1 == value) ...[
                    const Icon(Icons.check_circle_rounded, size: 17, color: MC.goldLight),
                    const SizedBox(width: 6),
                  ],
                  Text(tr(o.$2),
                      style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: o.$1 == value ? FontWeight.w700 : FontWeight.w500,
                          color: o.$1 == value ? Colors.white : MC.ink)),
                ]),
              ),
            ),
          ),
      ]);
}

/// يفتح شاشة فوق الشاشة الحالية، بزر رجوع.
Future<T?> openPage<T>(BuildContext context, String title, Widget page) {
  UsageCounter.hit(title);
  return Navigator.of(context).push<T>(
      MaterialPageRoute(
        builder: (_) => _HidingTitlePage(title: title, page: page),
      ),
    );
}

/// صفحة بعنوان يختفي عند النزول ويظهر عند الصعود (لمساحة قراءة أكبر)
class _HidingTitlePage extends StatefulWidget {
  final String title;
  final Widget page;
  const _HidingTitlePage({required this.title, required this.page});
  @override
  State<_HidingTitlePage> createState() => _HidingTitlePageState();
}

class _HidingTitlePageState extends State<_HidingTitlePage> {
  final _shown = ValueNotifier<bool>(true);

  @override
  void dispose() {
    _shown.dispose();
    super.dispose();
  }

  bool _onScroll(UserScrollNotification n) {
    if (n.metrics.axis == Axis.vertical && n.direction == ScrollDirection.idle && n.metrics.pixels <= 0) _shown.value = true;
    return false;
  }

  double _acc = 0;
  // حركة الإصبع في أي مكان تُخفي العنوان أو تُظهره فورًا
  void _drag(Offset d) {
    if (d.dy.abs() <= d.dx.abs()) return;
    _acc = (_acc.sign == d.dy.sign ? _acc : 0) + d.dy;
    if (_acc < -6) {
      _shown.value = false;
    } else if (_acc > 6) {
      _shown.value = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bar = AppBar(
      primary: false,
      title: Text(tr(widget.title), style: display(18)),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      foregroundColor: MC.ink,
    );
    return Scaffold(
      backgroundColor: MC.bg,
      body: Column(children: [
        Container(color: Colors.white, height: top),
        ValueListenableBuilder<bool>(
          valueListenable: _shown,
          child: bar,
          builder: (context, shown, child) => TweenAnimationBuilder<double>(
            tween: Tween(end: shown ? 1 : 0),
            duration: const Duration(milliseconds: 170),
            curve: Curves.easeOutCubic,
            child: child,
            builder: (context, f, child) => ClipRect(
              child: Align(alignment: Alignment.bottomCenter, heightFactor: f, child: Opacity(opacity: f, child: child)),
            ),
          ),
        ),
        Expanded(
          child: Listener(
            onPointerMove: (e) => _drag(e.delta),
            child: NotificationListener<UserScrollNotification>(
              onNotification: _onScroll,
              child: MediaQuery.removePadding(context: context, removeTop: true, child: widget.page),
            ),
          ),
        ),
      ]),
    );
  }
}

/// يعرض الجملة الأصلية: الصحيح بالأخضر والناقص بالأحمر.
class DiffView extends StatelessWidget {
  final List<(String, bool)> words;
  final List<String> extra;
  const DiffView({super.key, required this.words, this.extra = const []});

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final w in words)
              Text(
                w.$1,
                style: enText(20,
                        weight: FontWeight.w600, color: w.$2 ? MC.ok : MC.bad)
                    .copyWith(
                  decoration: w.$2 ? null : TextDecoration.underline,
                  decorationColor: MC.bad,
                  decorationThickness: 2,
                ),
              ),
          ]),
          if (extra.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 6, children: [
              for (final e in extra)
                Text(e, style: const TextStyle(color: MC.muted, decoration: TextDecoration.lineThrough, fontSize: 15)),
            ]),
          ],
        ]),
      );
}

String mmss(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
}

/// بطاقة تمرين كبيرة بتدرّج لوني
class FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title, desc;
  final Gradient gradient;
  final bool light;
  final VoidCallback onTap;
  const FeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.desc,
    required this.gradient,
    required this.onTap,
    this.light = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = light ? MC.ink : Colors.white;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: MS.glow(gradient.colors.last),
      ),
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(gradient: gradient, borderRadius: BorderRadius.circular(24)),
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: light ? Colors.white.withValues(alpha: 0.6) : Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: light ? MC.goldText : Colors.white, size: 24),
                ),
                const SizedBox(height: 12),
                Text(title, style: display(17, color: fg)),
                const SizedBox(height: 4),
                Text(desc,
                    style: TextStyle(
                        fontSize: 13, height: 1.5, color: light ? MC.body : Colors.white.withValues(alpha: 0.85))),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// شريط درجة لمعيار واحد (من 9)
class CritBar extends StatelessWidget {
  final Map c;
  const CritBar(this.c, {super.key});

  @override
  Widget build(BuildContext context) {
    final num v = (double.tryParse('${c['score']}') ?? 0).clamp(0.0, 9.0);
    final low = v < 6;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('${c['name'] ?? ''}', textDirection: TextDirection.ltr, style: enText(14))),
          Text(v.toStringAsFixed(v % 1 == 0 ? 0 : 1),
              style: TextStyle(fontWeight: FontWeight.w700, color: low ? MC.bad : MC.ink)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: v / 9,
            minHeight: 8,
            backgroundColor: low ? MC.coralSoft : MC.tealSoft,
            color: low ? MC.coral : MC.teal,
          ),
        ),
        const SizedBox(height: 4),
        Muted('${c['note_ar'] ?? ''}', size: 13),
      ]),
    );
  }
}

/// حلقة الدرجة الكبيرة
class ScoreRing extends StatelessWidget {
  final String value;
  final double fraction;
  final double size;
  const ScoreRing(this.value, this.fraction, {super.key, this.size = 96});
  @override
  Widget build(BuildContext context) => Semantics(
        label: 'الدرجة $value',
        excludeSemantics: true,
        child: SizedBox(
        width: size,
        height: size,
        child: Stack(alignment: Alignment.center, children: [
          CustomPaint(size: Size(size, size), painter: _RingPainter(fraction.clamp(0.0, 1.0), MC.tealSoft, MC.teal)),
          Text(value, textDirection: TextDirection.ltr, style: display(size * 0.3, color: MC.teal, weight: FontWeight.w800)),
        ]),
      ),
      );
}

class _RingPainter extends CustomPainter {
  final double f;
  final Color track, fill;
  _RingPainter(this.f, this.track, this.fill);
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * 0.1;
    final r = Rect.fromLTWH(w / 2, w / 2, size.width - w, size.height - w);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, 2 * math.pi, false, p..color = track);
    canvas.drawArc(r, -math.pi / 2, 2 * math.pi * f, false, p..color = fill);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.f != f;
}

/// الدرجة الكبيرة مع وصف
class BigScore extends StatelessWidget {
  final String value, label;
  const BigScore(this.value, this.label, {super.key});
  @override
  Widget build(BuildContext context) {
    final n = double.tryParse(value.replaceAll('%', '').trim());
    final frac = n == null ? 0.75 : (value.contains('%') ? n / 100 : n / 9);
    return Row(children: [
      ScoreRing(value, frac),
      const SizedBox(width: 16),
      Expanded(child: Text(label, style: const TextStyle(fontSize: 15, height: 1.6, color: MC.body))),
    ]);
  }
}

void snack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(tr(msg)), duration: const Duration(seconds: 2)));
}

String errText(Object e) => e.toString().replaceFirst('Exception: ', '');

// =====================================================================
// 🖼️ بطاقات الصور الموحّدة: كل الأقسام بنفس المقاس والزوايا والتظليل.
// =====================================================================

/// قسم من أقسام التطبيق، يُعرض كبطاقة صورة مربعة.
class Section {
  final String image, title, desc;
  final IconData icon;
  final Color tint;
  final VoidCallback onTap;
  final String? badge;
  const Section(this.image, this.title, this.desc, this.icon, this.tint, this.onTap, {this.badge});
}

class ImageCard extends StatefulWidget {
  final Section s;
  final double aspect;
  const ImageCard(this.s, {super.key, this.aspect = 1});
  @override
  State<ImageCard> createState() => _ImageCardState();
}

class _ImageCardState extends State<ImageCard> {
  bool down = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return Semantics(
      button: true,
      label: '${tr(s.title)}${s.badge != null ? '. ${s.badge}' : ''}',
      excludeSemantics: true,
      onTap: s.onTap,
      child: GestureDetector(
      onTapDown: (_) => setState(() => down = true),
      onTapCancel: () => setState(() => down = false),
      onTapUp: (_) => setState(() => down = false),
      onTap: s.onTap,
      child: AnimatedScale(
        scale: down ? 0.96 : 1,
        duration: const Duration(milliseconds: 140),
        child: AspectRatio(
          aspectRatio: widget.aspect,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(color: s.tint.withValues(alpha: 0.28), blurRadius: 22, offset: const Offset(0, 10)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: Stack(fit: StackFit.expand, children: [
                KeepColors(child: SectionArt(s.image)),
                // تظليل سفلي لقراءة النص
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.35, 0.7, 1],
                      colors: [Colors.transparent, MC.night.withValues(alpha: 0.55), MC.night.withValues(alpha: 0.92)],
                    ),
                  ),
                ),
                // إطار لامع رفيع
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.22), width: 1.2),
                  ),
                ),
                PositionedDirectional(
                  top: 10,
                  start: 10,
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(13),
                      boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 10)],
                    ),
                    child: Icon(s.icon, color: s.tint, size: 21),
                  ),
                ),
                if (s.badge != null)
                  PositionedDirectional(
                    top: 14,
                    end: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(gradient: MG.gold, borderRadius: BorderRadius.circular(99)),
                      child: Text(s.badge!, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: MC.night)),
                    ),
                  ),
                PositionedDirectional(
                  start: 14,
                  end: 14,
                  bottom: 12,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(tr(s.title), maxLines: 1, overflow: TextOverflow.ellipsis, style: display(17, color: Colors.white)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    ),
    );
  }
}

/// شبكة أقسام متجاوبة: عمودان على الهاتف، وثلاثة أو أربعة على الشاشات الأوسع.
class SectionGrid extends StatelessWidget {
  final List<Section> items;
  const SectionGrid(this.items, {super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final cols = c.maxWidth >= 760 ? (c.maxWidth / 250).floor().clamp(4, 7) : (c.maxWidth >= 520 ? 3 : 2);
        const gap = 14.0;
        final w = (c.maxWidth - (cols - 1) * gap) / cols;
        return Wrap(spacing: gap, runSpacing: gap, children: [
          for (final it in items) SizedBox(width: w, child: ImageCard(it)),
        ]);
      });
}

/// لافتة عريضة بصورة (للأقسام الكبيرة)
class ImageBanner extends StatelessWidget {
  final String image, title, desc;
  final String? cta;
  final VoidCallback? onTap;
  final double height;
  final Alignment focus;
  const ImageBanner({
    super.key,
    required this.image,
    required this.title,
    required this.desc,
    this.cta,
    this.onTap,
    this.height = 170,
    this.focus = Alignment.center,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: height,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(26), boxShadow: MS.glow(MC.deep)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Stack(fit: StackFit.expand, children: [
              KeepColors(child: SectionArt(image, alignment: focus)),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.centerStart,
                    end: AlignmentDirectional.centerEnd,
                    colors: [MC.night.withValues(alpha: 0.92), MC.deep.withValues(alpha: 0.55), Colors.transparent],
                    stops: const [0, 0.55, 1],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 260),
                    child: Text(tr(title), style: display(19, color: Colors.white, height: 1.35)),
                  ),
                  if (cta != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(gradient: MG.gold, borderRadius: BorderRadius.circular(99)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(tr(cta!), style: display(13, color: MC.night, weight: FontWeight.w700)),
                        const SizedBox(width: 6),
                        const Icon(Icons.arrow_back_rounded, size: 16, color: MC.night),
                      ]),
                    ),
                  ],
                ]),
              ),
            ]),
          ),
        ),
      );
}

/// عنوان قسم مع خط ذهبي صغير
class SectionTitle extends StatelessWidget {
  final String text;
  final String? action;
  final VoidCallback? onAction;
  const SectionTitle(this.text, {super.key, this.action, this.onAction});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 12),
        child: Row(children: [
          Container(width: 5, height: 22, decoration: BoxDecoration(gradient: MG.gold, borderRadius: BorderRadius.circular(9))),
          const SizedBox(width: 10),
          Expanded(child: Text(tr(text), style: display(18))),
          if (action != null)
            TextButton(onPressed: onAction, child: Text(tr(action!), style: const TextStyle(color: MC.teal, fontWeight: FontWeight.w700))),
        ]),
      );
}


/// الصورة الشخصية (أو الحرف الأول من الاسم)
/// الصورة الشخصية تُفكّ مرة واحدة وتُحفظ، حتى لا تومض عند كل إعادة رسم
String? _photoKey;
ImageProvider? _photoImg;
ImageProvider? _photo(String b64) {
  if (b64 != _photoKey) {
    _photoKey = b64;
    try {
      _photoImg = MemoryImage(base64Decode(b64));
    } catch (_) {
      _photoImg = null;
    }
  }
  return _photoImg;
}

class UserAvatar extends StatelessWidget {
  final double size;
  final Profile? profile;
  final bool ring;
  const UserAvatar({super.key, this.size = 40, this.profile, this.ring = true});

  @override
  Widget build(BuildContext context) {
    final p = profile;
    ImageProvider? img;
    if (p != null && p.photo.isNotEmpty) img = _photo(p.photo);
    final name = p?.name.trim() ?? '';
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(ring ? size * 0.06 : 0),
      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: MG.gold),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: img == null ? MG.ocean : null,
          image: img == null ? null : DecorationImage(image: img, fit: BoxFit.cover),
        ),
        alignment: Alignment.center,
        child: img != null
            ? null
            : (name.isNotEmpty
                ? Text(name.characters.first, style: display(size * 0.42, color: Colors.white))
                : Icon(Icons.person_rounded, color: Colors.white, size: size * 0.55)),
      ),
    );
  }
}

// =====================================================================
// 🎙️ زر الميكروفون المضيء مع موجة صوت متحركة (استوديو المحادثة)
// =====================================================================
class MicOrb extends StatefulWidget {
  final bool active;
  final VoidCallback onTap;
  final double size;

  /// لون التوهج والموجة (برتقالي في استوديو المحادثة)
  final Color glow;
  const MicOrb({super.key, required this.active, required this.onTap, this.size = 92, this.glow = const Color(0xFFFF7A1A)});
  @override
  State<MicOrb> createState() => _MicOrbState();
}

class _MicOrbState extends State<MicOrb> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      height: s * 1.7,
      child: AnimatedBuilder(
        animation: c,
        builder: (context, _) {
          final t = c.value;
          return LayoutBuilder(builder: (context, box) {
            final side = ((box.maxWidth - s * 1.7) / 2).clamp(0.0, 600.0).toDouble();
            return Directionality(
              textDirection: TextDirection.ltr,
              child: Row(children: [
                SizedBox(width: side, child: _wave(t, side, true)),
                SizedBox(
                  width: s * 1.7,
                  child: Stack(alignment: Alignment.center, children: [
                    // الحلقات النابضة
                    for (var k = 0; k < 2; k++)
                      Builder(builder: (_) {
                        final p = ((t + k * 0.5) % 1.0);
                        final on = widget.active;
                        return Container(
                          width: s * (1.0 + (on ? 0.65 : 0.25) * p),
                          height: s * (1.0 + (on ? 0.65 : 0.25) * p),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: widget.glow.withValues(alpha: (on ? 0.6 : 0.3) * (1 - p)), width: 2),
                          ),
                        );
                      }),
                    Semantics(
                      button: true,
                      label: widget.active ? 'إيقاف التسجيل' : 'ابدأ التحدّث',
                      child: GestureDetector(
                      onTap: widget.onTap,
                      child: Container(
                        width: s,
                        height: s,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(colors: [Color.lerp(widget.glow, Colors.white, 0.25)!, widget.glow]),
                          boxShadow: [
                            BoxShadow(
                              color: widget.glow.withValues(alpha: widget.active ? 0.75 : 0.5),
                              blurRadius: (widget.active ? 42 : 28) + 10 * math.sin(t * 2 * math.pi),
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Icon(widget.active ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: s * 0.42),
                      ),
                    ),
                    ),
                  ]),
                ),
                SizedBox(width: side, child: _wave(t, side, false)),
              ]),
            );
          });
        },
      ),
    );
  }

  /// أعمدة الموجة على جانبي الزر: تتحرك بقوة أثناء الاستماع، وتهدأ في الانتظار
  Widget _wave(double t, double w, bool left) {
    if (w < 20) return const SizedBox();
    final n = (w / 7).floor().clamp(3, 40).toInt();
    return Row(
      mainAxisAlignment: left ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: [
        for (var i = 0; i < n; i++)
          () {
            final d = left ? (n - i) : (i + 1); // المسافة عن الزر
            final fade = 1 - d / (n + 1);
            final amp = widget.active ? 1.0 : 0.18;
            final h = 4 + 46 * amp * fade * (0.5 + 0.5 * math.sin(t * 2 * math.pi * 2 + d * 0.9)).abs();
            return Container(
              width: 3,
              height: h,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: widget.glow.withValues(alpha: (widget.active ? 0.3 : 0.15) + (widget.active ? 0.7 : 0.4) * fade),
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }(),
      ],
    );
  }
}

/// رقم الإجابة الصحيحة في سؤال من الذكاء الاصطناعي، أيًّا كان شكلها:
/// رقم، أو رقم نصي، أو حرف (A/B/C)، أو نص الخيار نفسه
int? answerIndex(Map q) {
  final a = q['answer'];
  final opts = (q['options'] as List?) ?? const [];
  if (a is num) return a.toInt();
  final s = '${a ?? ''}'.trim();
  final n = int.tryParse(s);
  if (n != null) return n;
  if (s.length == 1 && RegExp('[A-Da-d]').hasMatch(s)) return s.toUpperCase().codeUnitAt(0) - 65;
  final i = opts.indexWhere((o) => '$o'.trim().toLowerCase() == s.toLowerCase());
  return i < 0 ? null : i;
}


/// رمز تعبيري متحرك (يطفو ويتمايل) لبطاقات الأقسام والقوائم
class AnimatedEmoji extends StatefulWidget {
  final String emoji;
  final double size;
  const AnimatedEmoji(this.emoji, {super.key, this.size = 28});
  @override
  State<AnimatedEmoji> createState() => _AnimatedEmojiState();
}

class _AnimatedEmojiState extends State<AnimatedEmoji> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: Duration(milliseconds: 1800 + (widget.emoji.hashCode % 7) * 170))..repeat(reverse: true);

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return Text(widget.emoji, style: TextStyle(fontSize: widget.size));
    return AnimatedBuilder(
      animation: a,
      builder: (context, child) {
        final v = Curves.easeInOut.transform(a.value);
        return Transform.translate(
          offset: Offset(0, -v * widget.size * 0.12),
          child: Transform.rotate(angle: (v - 0.5) * 0.18, child: Transform.scale(scale: 0.96 + v * 0.08, child: child)),
        );
      },
      child: Text(widget.emoji, style: TextStyle(fontSize: widget.size)),
    );
  }
}
