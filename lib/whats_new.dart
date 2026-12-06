import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme.dart';
import 'updater.dart';
import 'widgets.dart';

// =====================================================================
// 🎁 «الجديد في مدى»: بعد كل تحديث تظهر نافذة قصيرة بما أُضيف.
// أضف ملاحظات كل إصدار جديد في أعلى القائمة.
// =====================================================================
const releaseNotes = <String, List<String>>{
  '0.20.1': [
    'مزامنة أخف: استهلاك إنترنت أقل بكثير',
  ],
  '0.20.0': [
    '🎭 مسرح مدى (في «التعلّم ← المهارات»): ١٣ حوارًا ومسرحية وكلاسيكيات مبسّطة؛ اختر دورك وسُهيل يمثّل الباقي بأصوات مختلفة',
    'ألّف مسرحيتك، وارتجال مع سُهيل، والتمثيل بالمشاعر، وإخفاء السطور للحفظ، وتقييم الأداء وشارة «ممثل مدى»',
    'شارك مسرحية مع صديقك برمز من ٦ خانات',
    'استماع: اللهجات الأربع، ووسط الضوضاء، وإعلانات المطار، والبريد الصوتي، والردّ الناقص، والكلام المتّصل، والأرقام، ومحاضرة مع تدوين',
    'محادثة: ردّ في ٥ ثوانٍ، وصِف الصورة، وارفض بأدب، والحديث العابر، واشرح الخطوات، واحكِ قصة، وأعِد الصياغة، وعرض تقديمي',
    'قارن كلامك اليوم بكلامك قبل شهر',
  ],
  '0.19.0': [
    'مختبرات مدى (في «التعلّم ← مساري»): أكثر من ٣٠ أداة جديدة',
    'كتاب صوتي بتظليل الكلمات، وتظليل الجمل (Shadowing)، وإملاء سريع، ووضع النوم ووضع السيارة',
    'قصة مشتركة مع سُهيل، ومذكّرات يومية، وقصة مسلسلة تتطوّر مع مستواك',
    'أخبار مبسّطة، ومولّد بودكاست، وقياس الطلاقة، وأداء أدوار الأفلام',
    'تحضير TOEIC وDuolingo English Test',
    'مكالمات جديدة: مناظرة، ومقابلة صحفية، ونقاش جماعي',
    'توقّع درجة الآيلتس، وشهادات بها رمز QR للتحقق',
    'المتجر: إطارات للصورة وأصوات لسُهيل بنقاطك',
    'شخصية المعلّم (ودود/صارم/مرح/صبور)، ووضع عُسر القراءة، وتذكير في أفضل ساعة لك',
    'للمعلّمين: بنك واجبات مشترك ومقارنة مهارات الفصل',
    'إضافة للمتصفح: ظلّل كلمة ← «ابحث في مدى»',
  ],
  '0.18.0': [
    'على ويندوز: اسم التطبيق صار Mada.exe',
    'رقم الإصدار الصحيح في أسفل الإعدادات',
  ],
  '0.17.0': [
    'مكالمة صوتية حيّة مع سُهيل: تتكلّم فيردّ بصوته فورًا',
    'مواقف الحياة: المطار والمطعم والبنك والطبيب ومقابلة العمل… مع تقييم في النهاية',
    'تصحيح النطق حرفًا بحرف بالألوان',
    'خطة الآيلتس اليومية حتى موعد امتحانك',
    'اكتب بخطّ يدك على الشاشة ويصحّحه سُهيل (مع وضع الإملاء)',
    'للمعلّمين: واجبات تُصحَّح تلقائيًا وتقرير الفصل PDF وإرسال التقارير لأولياء الأمور',
    'شجرة الإنجاز وتحدي الشهر ورفّ الشارات',
    'تحديثات أصغر حجمًا لأندرويد، وقناة للنسخ التجريبية',
  ],
  '0.16.0': [
    'اختبار مستوى تكيّفي: نصف الوقت ودقة أعلى',
    'مراجعة صوتية بلا يدين: سُهيل ينطق الكلمة وأنت تقول معناها',
    'وقفات أسئلة سريعة داخل الأفلام',
    'تقرير أسبوعي بنقاط ضعفك وخطة للأسبوع القادم',
    'تحديات بين الأصدقاء ودوري أسبوعي حسب المستوى',
    'الأفلام تُشغَّل من الإنترنت ويمكن تنزيلها للمشاهدة بلا اتصال، فصغر حجم التطبيق',
    'بحث عام في التطبيق كله (Ctrl + F)',
    'كلمة اليوم في الصفحة الرئيسية، وويدجت على شاشة الهاتف',
  ],
};

class WhatsNew {
  static const _k = 'mada_seen_version';

  static Future<void> showIfUpdated(BuildContext context) async {
    final p = await SharedPreferences.getInstance();
    final seen = p.getString(_k);
    await p.setString(_k, appVersion);
    if (seen == null || seen == appVersion) return; // أول تثبيت أو نفس الإصدار
    final notes = releaseNotes[appVersion];
    if (notes == null || !context.mounted) return;
    await show(context, notes);
  }

  static Future<void> show(BuildContext context, List<String> notes) => showDialog(
        context: context,
        builder: (c) => AlertDialog(
          icon: const Icon(Icons.celebration_rounded, color: MC.coral, size: 40),
          title: Tx('الجديد في مدى $appVersion'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final n in notes)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Padding(padding: EdgeInsets.only(top: 3), child: Icon(Icons.auto_awesome_rounded, size: 16, color: MC.violet)),
                      const SizedBox(width: 8),
                      Expanded(child: Tx(n, style: const TextStyle(height: 1.5))),
                    ]),
                  ),
              ]),
            ),
          ),
          actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Tx('رائع!'))],
        ),
      );
}
