import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

// =====================================================================
// 🗒️ ملاحظاتي: ملاحظات مرتبطة بالدروس والأفلام والكلمات، تُكتب من أي مكان
// بزر «ملاحظة»، وتُجمع هنا مع البحث والتصفية حسب المصدر.
// =====================================================================

/// يفتح نافذة كتابة ملاحظة مرتبطة بمصدر (ref) مثل «فيلم: The Space Dream»
Future<void> addNoteDialog(BuildContext context, String ref, {Map<String, dynamic>? edit}) async {
  final c = TextEditingController(text: '${edit?['text'] ?? ''}');
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(edit == null ? 'ملاحظة جديدة' : 'تعديل الملاحظة'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (ref.isNotEmpty) Pill(ref, bg: MC.tealSoft, fg: MC.teal, icon: Icons.link_rounded),
        const SizedBox(height: 10),
        TextField(controller: c, autofocus: true, minLines: 3, maxLines: 8, decoration: const InputDecoration(hintText: 'اكتب ما تريد تذكّره…')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Tx('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Tx('احفظ')),
      ],
    ),
  );
  if (ok == true && context.mounted) {
    AppScope.read(context).saveNote(c.text, ref, edit?['id'] as String?);
    snack(context, 'حُفظت الملاحظة في «ملاحظاتي»');
  }
  c.dispose();
}

/// زر صغير يضاف إلى أي صفحة لكتابة ملاحظة عنها
class NoteButton extends StatelessWidget {
  final String ref;
  final Color? color;
  const NoteButton(this.ref, {super.key, this.color});
  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'أضف ملاحظة',
        onPressed: () => addNoteDialog(context, ref),
        icon: Icon(Icons.edit_note_rounded, color: color ?? MC.muted),
      );
}

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});
  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  String q = '';
  String ref = '';

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final refs = s.notes.map((n) => '${n['ref']}').where((r) => r.isNotEmpty).toSet().toList();
    final list = s.notes.reversed
        .where((n) => ref.isEmpty || n['ref'] == ref)
        .where((n) => q.isEmpty || '${n['text']} ${n['ref']}'.toLowerCase().contains(q.toLowerCase()))
        .toList();
    return PageBody(children: [
      Row(children: [
        Expanded(child: Tx('ملاحظاتي', style: display(24, weight: FontWeight.w800))),
        FilledButton.icon(onPressed: () => addNoteDialog(context, ''), icon: const Icon(Icons.add_rounded), label: const Tx('ملاحظة')),
      ]),
      const SizedBox(height: 10),
      TextField(
        onChanged: (v) => setState(() => q = v),
        decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'ابحث في ملاحظاتك…'),
      ),
      if (refs.isNotEmpty) ...[
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 6, children: [
          ChoiceChip(label: const Tx('الكل'), selected: ref.isEmpty, onSelected: (_) => setState(() => ref = '')),
          for (final r in refs) ChoiceChip(label: Text(r), selected: ref == r, onSelected: (_) => setState(() => ref = r)),
        ]),
      ],
      const SizedBox(height: 12),
      if (list.isEmpty)
        const Panel(child: Muted('لا ملاحظات بعد. اضغط زر الملاحظة في أي درس أو فيلم لتكتب ما تريد تذكّره.'))
      else
        for (final n in list)
          Panel(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                if ('${n['ref']}'.isNotEmpty) Flexible(child: Pill('${n['ref']}', bg: MC.tealSoft, fg: MC.teal, icon: Icons.link_rounded)),
                const Spacer(),
                Text('${n['d']}', style: const TextStyle(color: MC.muted, fontSize: 12)),
                IconButton(
                  tooltip: 'تعديل',
                  icon: const Icon(Icons.edit_rounded, size: 18, color: MC.muted),
                  onPressed: () => addNoteDialog(context, '${n['ref']}', edit: n),
                ),
                IconButton(
                  tooltip: 'حذف',
                  icon: const Icon(Icons.delete_outline_rounded, size: 18, color: MC.bad),
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Tx('حذف الملاحظة؟'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Tx('إلغاء')),
                          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Tx('احذف')),
                        ],
                      ),
                    );
                    if (ok == true) s.deleteNote('${n['id']}');
                  },
                ),
              ]),
              SelectableText('${n['text']}', style: const TextStyle(height: 1.6, fontSize: 15)),
            ]),
          ),
    ]);
  }
}
