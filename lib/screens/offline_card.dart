import 'package:flutter/material.dart';

import '../film_store.dart';
import '../theme.dart';
import '../video_stories.dart';
import '../widgets.dart';

/// 📴 بطاقة «بلا إنترنت» في الإعدادات: تنزيل كل الأفلام أو حذفها.
/// الدروس والقواعد والكلمات والقصص المكتوبة تعمل بلا إنترنت دائمًا.
class OfflineCard extends StatefulWidget {
  const OfflineCard({super.key});
  @override
  State<OfflineCard> createState() => _OfflineCardState();
}

class _OfflineCardState extends State<OfflineCard> {
  int? doing; // رقم الفيلم الجاري تنزيله
  double part = 0;
  bool stop = false;

  Future<void> _all() async {
    setState(() => stop = false);
    final list = videoStories.where((s) => !FilmStore.saved(s)).toList();
    for (final (i, s) in list.indexed) {
      if (!mounted || stop) break;
      setState(() {
        doing = i + 1;
        part = 0;
      });
      final err = await FilmStore.save(s, (p) {
        if (mounted) setState(() => part = p);
      });
      if (err != null) {
        if (mounted) snack(context, err);
        break;
      }
    }
    if (mounted) setState(() => doing = null);
  }

  Future<void> _clear() async {
    for (final s in videoStories) {
      await FilmStore.remove(s);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (!FilmStore.canSave) {
      return const Tx('في المتصفح تُشغَّل الأفلام من الإنترنت فقط.', style: TextStyle(color: MC.muted));
    }
    final n = FilmStore.savedCount, total = videoStories.length;
    final all = n == total;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Tx('الدروس والكلمات والقصص المكتوبة تعمل بلا إنترنت دائمًا. الأفلام تُشغَّل من الإنترنت، ويمكنك تنزيلها هنا.',
          style: TextStyle(color: MC.muted, height: 1.5)),
      const SizedBox(height: 8),
      Tx('الأفلام المحفوظة: $n من $total (${FilmStore.savedSize} ميجابايت)', style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 10),
      if (doing != null) ...[
        LinearProgressIndicator(value: part == 0 ? null : part, minHeight: 8, borderRadius: BorderRadius.circular(9), color: MC.coral),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(child: Tx('جارٍ تنزيل الفيلم $doing…', style: const TextStyle(color: MC.muted))),
          TextButton(onPressed: () => setState(() => stop = true), child: const Tx('إيقاف')),
        ]),
      ] else
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(
            onPressed: all ? null : _all,
            icon: const Icon(Icons.download_for_offline_rounded),
            label: Tx(all ? 'كل الأفلام محفوظة' : 'نزّل كل الأفلام (≈٨٥ ميجابايت)'),
          ),
          if (n > 0) OutlinedButton.icon(onPressed: _clear, icon: const Icon(Icons.delete_outline_rounded), label: const Tx('احذف الأفلام المحفوظة')),
        ]),
    ]);
  }
}
