import 'package:flutter/material.dart';

import '../sections.dart';
import '../state.dart';
import '../theme.dart';
import '../video_stories.dart';
import '../widgets.dart';
import 'dictionary.dart';
import 'grammar.dart';
import 'video_story.dart';

// =====================================================================
// 🔎 البحث العام: اكتب «present perfect» أو «رحلة» فتظهر الأقسام والدروس
// والكلمات والأفلام المطابقة، وإن لم يوجد شيء فابحث في القاموس.
// =====================================================================

class _Hit {
  final String title, sub, kind;
  final IconData icon;
  final Color color;
  final VoidCallback open;
  final int score;
  _Hit(this.title, this.sub, this.kind, this.icon, this.color, this.open, this.score);
}

String _norm(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[ً-ٰٟـ]'), '')
    .replaceAll(RegExp('[إأآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .trim();

/// درجة التطابق: ٣ يبدأ بالبحث، ٢ يحتوي كلمة تبدأ به، ١ يحتويه، ٠ لا
int _match(String text, String q) {
  final t = _norm(text);
  if (t.startsWith(q)) return 3;
  if (t.split(RegExp(r'[\s/·,()–-]+')).any((w) => w.startsWith(q))) return 2;
  return t.contains(q) ? 1 : 0;
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final c = TextEditingController();
  String q = '';

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  List<_Hit> _search(BuildContext context, AppState s) {
    final query = _norm(q);
    if (query.length < 2) return [];
    final hits = <_Hit>[];
    // الأقسام
    for (final (part, list) in learnParts(context)) {
      for (final sec in list) {
        final m = _match(sec.title, query) * 2;
        if (m > 0) hits.add(_Hit(tr(sec.title), tr(part), 'قسم', sec.icon, sec.tint, sec.onTap, m + 2));
      }
    }
    // دروس القواعد
    for (final (_, levelName, lessons) in grammarLevels) {
      for (final l in lessons) {
        final m = [_match(l.en, query), _match(l.ar, query)].reduce((a, b) => a > b ? a : b);
        if (m > 0) {
          hits.add(_Hit(l.ar, '${l.en} · $levelName', 'درس قواعد', Icons.account_tree_rounded, MC.teal,
              () => openPage(context, l.ar, GrammarLessonScreen(lesson: l)), m + 1));
        }
      }
    }
    // كلماتي
    for (final w in s.words) {
      final m = [_match(w.word, query), _match(w.ar, query)].reduce((a, b) => a > b ? a : b);
      if (m > 0) {
        hits.add(_Hit(w.word, w.ar, 'كلمة محفوظة', Icons.style_rounded, MC.coral,
            () => openPage(context, 'القاموس', DictionaryScreen(query: w.word)), m));
      }
    }
    // الأفلام: العنوان أو مفرداتها
    for (final f in videoStories) {
      var m = [_match(f.title, query), _match(f.titleAr, query)].reduce((a, b) => a > b ? a : b) * 2;
      String sub = '${f.level} · ${f.minutes} د';
      for (final (en, ar) in f.vocab) {
        final v = [_match(en, query), _match(ar, query)].reduce((a, b) => a > b ? a : b);
        if (v > 0 && m == 0) {
          m = v;
          sub = '${tr('فيه الكلمة')}: $en ($ar)';
        }
      }
      if (m > 0) {
        hits.add(_Hit(f.titleAr, sub, 'فيلم', Icons.movie_rounded, MC.violet,
            () => openPage(context, f.titleAr, VideoStoryScreen(story: f)), m));
      }
    }
    hits.sort((a, b) => b.score.compareTo(a.score));
    return hits.take(60).toList();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final hits = _search(context, s);
    return PageBody(children: [
      TextField(
        controller: c,
        autofocus: true,
        onChanged: (v) => setState(() => q = v),
        decoration: InputDecoration(
          hintText: tr('ابحث عن قسم أو درس أو كلمة أو فيلم…'),
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: q.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => setState(() {
                    c.clear();
                    q = '';
                  })),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(99), borderSide: BorderSide.none),
        ),
      ),
      const SizedBox(height: 14),
      if (_norm(q).length < 2)
        const Muted('مثلًا: present perfect، المحادثة، رحلة، Coffee…')
      else ...[
        for (final h in hits)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              child: ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                onTap: h.open,
                leading: CircleAvatar(backgroundColor: h.color.withValues(alpha: 0.15), child: Icon(h.icon, color: h.color)),
                title: Text(h.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(h.sub, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: Tx(h.kind, style: const TextStyle(color: MC.muted, fontSize: 12)),
              ),
            ),
          ),
        Material(
          color: MC.coralSoft,
          borderRadius: BorderRadius.circular(20),
          child: ListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            leading: const Icon(Icons.translate_rounded, color: MC.coral),
            title: Tx('ابحث عن «${q.trim()}» في القاموس'),
            onTap: () => openPage(context, 'القاموس', DictionaryScreen(query: q.trim())),
          ),
        ),
      ],
    ]);
  }
}
