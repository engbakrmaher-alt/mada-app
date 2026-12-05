import 'package:flutter/material.dart';

import '../cloud.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

// =====================================================================
// 👥 عدة متعلّمين على الجهاز نفسه (9.9)
// لكل متعلّم تقدّمه وكلماته واختباراته؛ والإعدادات العامة ومفاتيح الذكاء الاصطناعي مشتركة.
// =====================================================================

Future<void> showUsersSheet(BuildContext context) => showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => const _UsersSheet(),
    );

class _UsersSheet extends StatelessWidget {
  const _UsersSheet();

  Future<void> _add(BuildContext context) async {
    final s = AppScope.read(context);
    final name = TextEditingController();
    var kid = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Tx('متعلّم جديد'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, autofocus: true, decoration: const InputDecoration(labelText: 'الاسم')),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: kid,
              onChanged: (v) => set(() => kid = v),
              title: const Tx('طفل (وضع الصغار)'),
              subtitle: const Tx('واجهة مبسّطة ومحتوى آمن', style: TextStyle(fontSize: 12)),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Tx('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, name.text.trim().isNotEmpty), child: const Tx('أضف')),
          ],
        ),
      ),
    );
    final n = name.text.trim();
    name.dispose();
    if (ok != true) return;
    if (context.mounted) Navigator.pop(context);
    if (Cloud.signedIn) {
      await Cloud.sync(s);
      await Cloud.signOut();
    }
    await s.addUser(n, kid: kid);
    if (kid && s.settings.parentPin.isEmpty && context.mounted) {
      snack(context, 'نصيحة: اضبط «رمز وليّ الأمر» من الإعدادات لحماية وضع الصغار.');
    }
  }

  Future<void> _remove(BuildContext context, Map u) async {
    final s = AppScope.read(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('حذف «${s.userName(u)}»؟'),
        content: const Tx('ستُحذف كل بيانات هذا المتعلّم من الجهاز: نقاطه وكلماته واختباراته. لا يمكن التراجع.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Tx('إلغاء')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: MC.bad), onPressed: () => Navigator.pop(c, true), child: const Tx('احذف')),
        ],
      ),
    );
    if (ok == true) await s.removeUser('${u['id']}');
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Tx('من يتعلّم الآن؟', style: display(20, weight: FontWeight.w800)),
          const Muted('لكل متعلّم تقدّمه الخاص على هذا الجهاز.', size: 13),
          const SizedBox(height: 10),
          for (final u in s.users)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 6),
              leading: CircleAvatar(
                backgroundColor: (u['kid'] == true ? MC.peach : MC.violet).withValues(alpha: 0.18),
                child: Text(u['kid'] == true ? '🧸' : s.userName(u).characters.first, style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
              title: Text(s.userName(u), style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(u['kid'] == true ? 'وضع الصغار' : (u['id'] == 'main' ? 'الحساب الأساسي' : 'متعلّم'), style: const TextStyle(fontSize: 12)),
              selected: u['id'] == s.currentUser,
              trailing: u['id'] == s.currentUser
                  ? const Icon(Icons.check_circle_rounded, color: MC.ok, semanticLabel: 'الحالي')
                  : (u['id'] == 'main' ? null : IconButton(tooltip: 'احذف', onPressed: () => _remove(context, u), icon: const Icon(Icons.delete_outline_rounded))),
              onTap: u['id'] == s.currentUser
                  ? null
                  : () async {
                      Navigator.pop(context);
                      // لكل متعلّم حسابه على الخادم: نرفع تغييرات الحالي ثم نخرج من حسابه
                      if (Cloud.signedIn) {
                        await Cloud.sync(s);
                        await Cloud.signOut();
                      }
                      await s.switchUser('${u['id']}');
                    },
            ),
          const SizedBox(height: 6),
          OutlinedButton.icon(onPressed: () => _add(context), icon: const Icon(Icons.person_add_alt_1_rounded), label: const Tx('أضف متعلّمًا')),
        ]),
      ),
    );
  }
}
