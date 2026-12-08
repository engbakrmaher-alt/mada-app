import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../placement_data.dart';
import '../state.dart';
import 'community.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';
import '../updater.dart';
import 'offline_card.dart';
import 'admin.dart';
import '../extras.dart';
import '../reminders.dart';
import 'account.dart';
import 'placement.dart';

/// الإعدادات: مجموعات مرتبة (الملف الشخصي، التعلّم والصوت، المظهر، الذكاء الاصطناعي، البيانات).
class SettingsScreen extends StatefulWidget {
  final VoidCallback onDone;
  const SettingsScreen({super.key, required this.onDone});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late Profile p;
  late AppSettings st;
  final name = TextEditingController();
  final field = TextEditingController();
  final claudeKey = TextEditingController();
  final geminiKey = TextEditingController();
  final claudeModel = TextEditingController();
  final claudeQuick = TextEditingController();
  final geminiModel = TextEditingController();
  final geminiQuick = TextEditingController();
  final pin = TextEditingController();
  bool _init = false, showKeys = false;
  int sec = 0;
  int? _open; // المجموعة المفتوحة (على الهاتف)
  bool _wide = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    final s = AppScope.read(context);
    p = (s.profile ?? Profile()).copy();
    st = s.settings.copy();
    name.text = p.name;
    field.text = p.field;
    claudeKey.text = st.claudeKey;
    geminiKey.text = st.geminiKey;
    claudeModel.text = st.claudeModel;
    claudeQuick.text = st.claudeQuickModel;
    geminiModel.text = st.geminiModel;
    geminiQuick.text = st.geminiQuickModel;
    pin.text = st.parentPin;
  }

  @override
  void dispose() {
    for (final c in [name, field, claudeKey, geminiKey, claudeModel, claudeQuick, geminiModel, geminiQuick, pin]) {
      c.dispose();
    }
    super.dispose();
  }

  String _or(TextEditingController c, String def) => c.text.trim().isEmpty ? def : c.text.trim();

  void save() {
    final s = AppScope.read(context);
    final photo = s.profile?.photo ?? p.photo; // قد تكون الصورة تغيّرت من هنا
    p
      ..name = name.text.trim()
      ..field = field.text.trim()
      ..photo = photo
      ..dialect = 'msa';
    st
      ..claudeKey = claudeKey.text.trim()
      ..geminiKey = geminiKey.text.trim()
      ..claudeModel = _or(claudeModel, 'claude-sonnet-5-5')
      ..claudeQuickModel = _or(claudeQuick, 'claude-haiku-5-5')
      ..geminiModel = _or(geminiModel, 'gemini-3.6-flash')
      ..geminiQuickModel = _or(geminiQuick, 'gemini-3.5-flash-lite')
      ..parentPin = latinDigits(pin.text.trim()).replaceAll(RegExp(r'[^0-9]'), '');
    s.saveProfile(p.copy());
    s.saveSettings(st.copy());
    applyReminder(st).then((msg) {
      if (msg != null && st.reminder && mounted) snack(context, msg);
    });
    snack(context, 'حُفظت الإعدادات');
    widget.onDone();
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Tx('مسح التقدّم؟'),
        content: const Tx('ستُحذف النقاط والأيام والكلمات المحفوظة والقصص والدروس المكتملة. لا يمكن التراجع عن ذلك.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Tx('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: MC.bad),
            onPressed: () => Navigator.pop(c, true),
            child: const Tx('امسح'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      AppScope.read(context).resetProgress();
      snack(context, 'مُسح التقدّم');
    }
  }

  // ------------------------------------------------------------ مكوّنات التصميم
  /// مجموعة قابلة للطي: تظهر مطوية بعنوان وملخّص، وتُفتح واحدة فقط في كل مرة
  Widget _group(int i, String title, String sub, IconData icon, Gradient g, List<Widget> children) {
    final open = _wide || _open == i;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: MS.soft),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _wide ? null : () => setState(() => _open = open ? null : i),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(gradient: g, borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: display(15.5)),
                    if (!open) Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: MC.muted, fontSize: 12)),
                  ]),
                ),
                if (!_wide)
                  AnimatedRotation(
                    turns: open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(Icons.expand_more_rounded, color: MC.muted),
                  ),
              ]),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: open
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                )
              : const SizedBox(width: double.infinity),
        ),
      ]),
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 8),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, color: MC.body)),
      );

  Widget _switch(String title, String sub, bool v, ValueChanged<bool> on) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              Muted(sub, size: 12.5),
            ]),
          ),
          Switch(value: v, onChanged: on, activeTrackColor: MC.teal),
        ]),
      );

  Widget _ltrField(TextEditingController c, String label, {bool secret = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: TextField(
            controller: c,
            obscureText: secret && !showKeys,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(labelText: label),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final live = AppScope.of(context).profile;
    _wide = MediaQuery.sizeOf(context).width >= 980;
    final groups = <Widget>[
      // ------------------------------------------------ الملف الشخصي
      _group(0, 'الملف الشخصي', 'الاسم والصورة والمستوى والهدف', Icons.person_rounded, MG.ocean, [
        Row(children: [
          GestureDetector(
            onTap: () => AccountScreen.pickPhoto(context),
            child: UserAvatar(size: 76, profile: live ?? p),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              OutlinedButton.icon(
                onPressed: () => AccountScreen.pickPhoto(context),
                icon: const Icon(Icons.photo_library_rounded),
                label: const Tx('اختر صورة شخصية'),
              ),
              if ((live?.photo ?? '').isNotEmpty)
                TextButton(
                  onPressed: () {
                    final s = AppScope.read(context);
                    s.saveProfile((s.profile ?? Profile()).copy()..photo = '');
                  },
                  child: const Tx('إزالة الصورة', style: TextStyle(color: MC.bad)),
                ),
            ]),
          ),
        ]),
        _label('الاسم'),
        TextField(controller: name, decoration: const InputDecoration(hintText: 'اكتب اسمك')),
        _label('مستواك في الإنجليزية'),
        Choice<String>(
          options: const [
            ('pa1', 'Pre-A1'), ('a1', 'A1'), ('a2', 'A2'), ('b1', 'B1'), ('b2', 'B2'), ('c1', 'C1'), ('c2', 'C2')
          ],
          value: p.level,
          onChanged: (v) => setState(() => p.level = v),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Muted(levelAr[p.level] ?? '', size: 13),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () async {
              final lvl = await openPage<String>(context, 'اختبار المستوى', const PlacementScreen());
              if (lvl != null && mounted) setState(() => p.level = lvl);
            },
            icon: const Icon(Icons.quiz_rounded),
            label: const Tx('لست متأكدًا؟ أجرِ اختبار المستوى'),
          ),
        ),
        _label('هدفك من تعلّم الإنجليزية'),
        Choice<String>(
          options: const [('work', 'العمل والمراسلات'), ('ielts', 'الآيلتس'), ('daily', 'الحياة اليومية'), ('travel', 'السفر')],
          value: p.goal,
          onChanged: (v) => setState(() => p.goal = v),
        ),
        _label('مجال عملك أو دراستك'),
        TextField(
          controller: field,
          decoration: const InputDecoration(hintText: 'مثل: الإنتاج الصناعي، المبيعات، المحاسبة، التمريض…'),
        ),
        _switch('وضع الصغار', 'واجهة مبسّطة وآمنة للأطفال، ومحتوى ذكاء اصطناعي مناسب لأعمارهم', p.kid, (v) => setState(() => p.kid = v)),
        _label('رمز وليّ الأمر (اختياري)'),
        TextField(
          controller: pin,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: 6,
          decoration: const InputDecoration(hintText: '٤ أرقام تحمي الإعدادات والخروج من وضع الصغار', counterText: ''),
        ),
      ]),

      // ------------------------------------------------ التعلّم والصوت
      _group(1, 'الصوت والشرح', 'اللهجة والسرعة وأسلوب الشرح وشخصية سُهيل', Icons.record_voice_over_rounded, MG.coral, [
        _label('اللهجة الإنجليزية في النطق'),
        Choice<String>(
          options: const [('en-US', 'الأمريكية'), ('en-GB', 'البريطانية')],
          value: st.accent,
          onChanged: (v) => setState(() => st.accent = v),
        ),
        _label('سرعة النطق'),
        Row(children: [
          const Icon(Icons.slow_motion_video_rounded, color: MC.muted),
          Expanded(
            child: Slider(
              value: st.voiceSpeed.clamp(0.6, 1.4),
              min: 0.6,
              max: 1.4,
              divisions: 8,
              activeColor: MC.teal,
              label: '${(st.voiceSpeed * 100).round()}%',
              onChanged: (v) => setState(() => st.voiceSpeed = v),
            ),
          ),
          const Icon(Icons.speed_rounded, color: MC.muted),
        ]),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () {
              Voice.I.configure(speed: st.voiceSpeed, accent: st.accent);
              Voice.I.say('Hello! This is how I sound. Practice makes progress.');
            },
            icon: const Icon(Icons.volume_up_rounded),
            label: const Tx('جرّب الصوت'),
          ),
        ),
        _switch('نطق ردود المحادثة تلقائيًا', 'يقرأ ردّ المحاور بصوت مسموع فور وصوله', st.autoSpeak,
            (v) => setState(() => st.autoSpeak = v)),
        _switch('إظهار الترجمة العربية', 'تظهر الترجمة تحت الجمل الإنجليزية في التمارين', st.showTranslation,
            (v) => setState(() => st.showTranslation = v)),
        _label('أسلوب الشرح الذي يناسبك'),
        Choice<String>(
          options: const [('simple', 'مختصر وبسيط'), ('detailed', 'مفصّل خطوة بخطوة'), ('examples', 'بالأمثلة')],
          value: p.explain,
          onChanged: (v) => setState(() => p.explain = v),
        ),
        _label('مستوى الكلمات في الردود والأمثلة'),
        Choice<String>(
          options: const [('easier', 'أسهل من مستواي'), ('level', 'على قدر مستواي'), ('harder', 'تحدَّني قليلًا')],
          value: p.vocab,
          onChanged: (v) => setState(() => p.vocab = v),
        ),
        const SizedBox(height: 14),
        const PersonalizeCard(),
      ]),

      // ------------------------------------------------ الخطة والتذكير
      _group(2, 'الخطة والتذكير', 'مدة الجلسة وأيام الراحة والتذكير اليومي', Icons.event_available_rounded, MG.mint, [
        _label('مدة جلستك اليومية'),
        Choice<int>(
          options: const [(5, '٥ دقائق'), (10, '١٠ دقائق'), (20, '٢٠ دقيقة'), (30, '٣٠ دقيقة')],
          value: st.sessionMinutes,
          onChanged: (v) => setState(() => st.sessionMinutes = v),
        ),
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Muted('تُبنى خطة «جلسة اليوم» في الرئيسية على هذه المدة.', size: 12.5),
        ),
        _label('أيام الراحة في الأسبوع'),
        Choice<int>(
          options: const [(0, 'بلا راحة'), (1, 'يوم واحد'), (2, 'يومان')],
          value: st.restDays,
          onChanged: (v) => setState(() => st.restDays = v),
        ),
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Muted('يوم الراحة لا يقطع سلسلتك، ولا يُحسب فيها.', size: 12.5),
        ),
        _switch('تذكير يومي', 'إشعار في الوقت الذي تختاره بالنشاط الذي تفضّله', st.reminder, (v) => setState(() => st.reminder = v)),
        if (st.reminder) ...[
          Row(children: [
            const Icon(Icons.schedule_rounded, color: MC.muted),
            const SizedBox(width: 8),
            Text('الوقت: ${st.reminderHour.toString().padLeft(2, '0')}:${st.reminderMinute.toString().padLeft(2, '0')}',
                textDirection: TextDirection.ltr, style: const TextStyle(fontWeight: FontWeight.w700)),
            const Spacer(),
            TextButton(
              onPressed: () async {
                final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: st.reminderHour, minute: st.reminderMinute));
                if (t != null) {
                  setState(() {
                    st.reminderHour = t.hour;
                    st.reminderMinute = t.minute;
                  });
                }
              },
              child: const Tx('غيّر الوقت'),
            ),
          ]),
          // التذكير الذكي: أكثر ساعة تفتح فيها التطبيق عادةً
          if (Extras.I.bestHour != null && Extras.I.bestHour != st.reminderHour)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => setState(() {
                  st.reminderHour = Extras.I.bestHour!;
                  st.reminderMinute = 0;
                }),
                icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                label: Tx('اقتراح ذكي: الساعة ${Extras.I.bestHour.toString().padLeft(2, '0')}:00 (وقتك المعتاد)'),
              ),
            ),
          _label('بماذا يذكّرك؟'),
          Choice<String>(options: reminderKinds, value: st.reminderKind, onChanged: (v) => setState(() => st.reminderKind = v)),
        ],
      ]),

      // ------------------------------------------------ المظهر
      _group(3, 'المظهر واللغة', 'لغة الواجهة وحجم الخط والحركة', Icons.palette_rounded, MG.plum, [
        _label('لغة الواجهة · Interface language'),
        Choice<String>(
          options: const [('ar', 'العربية'), ('en', 'English')],
          value: st.uiLang,
          onChanged: (v) => setState(() => st.uiLang = v),
        ),
        _switch('حركة صور الأقسام', 'الشمس والمظلّة والحبال والكتب… تتحرك في بطاقات الأقسام', st.animArt, (v) => setState(() => st.animArt = v)),
        _switch('تباين عالٍ', 'ألوان أوضح وخط أعرض لراحة القراءة', st.highContrast, (v) => setState(() => st.highContrast = v)),
        _label('حجم الخط'),
        Row(children: [
          const Tx('أ', style: TextStyle(fontSize: 14, color: MC.muted)),
          Expanded(
            child: Slider(
              value: st.textScale.clamp(0.85, 1.5),
              min: 0.85,
              max: 1.5,
              divisions: 13,
              activeColor: MC.teal,
              label: '${(st.textScale * 100).round()}%',
              onChanged: (v) => setState(() => st.textScale = v),
            ),
          ),
          const Tx('أ', style: TextStyle(fontSize: 24, color: MC.muted)),
        ]),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: MC.bg, borderRadius: BorderRadius.circular(14)),
          child: Tx('معاينة: أتقن الإنجليزية، وانطلق إلى العالم.', style: TextStyle(fontSize: 15 * st.textScale)),
        ),
      ]),

      // ------------------------------------------------ الذكاء الاصطناعي
      _group(4, 'الذكاء الاصطناعي', 'المزوّد والمفتاح وتوفير البيانات', Icons.auto_awesome_rounded, MG.gold, [
        const Muted('يُحفظ المفتاح على جهازك فقط. لا تشاركه مع أحد.'),
        _label('المزوّد'),
        Choice<String>(
          options: const [('gemini', 'Gemini (له خطة مجانية)'), ('claude', 'Claude')],
          value: st.provider,
          onChanged: (v) => setState(() => st.provider = v),
        ),
        const SizedBox(height: 14),
        if (st.provider == 'claude') ...[
          _ltrField(claudeKey, 'Claude API key (sk-ant-…)', secret: true),
          const Muted('تنشئه من console.anthropic.com ثم API Keys'),
        ] else ...[
          _ltrField(geminiKey, 'Gemini API key', secret: true),
          const Muted('تنشئه من aistudio.google.com ثم Get API key'),
        ],
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => setState(() => showKeys = !showKeys),
            icon: Icon(showKeys ? Icons.visibility_off_rounded : Icons.visibility_rounded),
            label: Text(showKeys ? 'إخفاء المفتاح' : 'إظهار المفتاح'),
          ),
        ),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          shape: const Border(),
          collapsedShape: const Border(),
          title: const Tx('إعدادات متقدمة (أسماء النماذج)', style: TextStyle(fontWeight: FontWeight.w600)),
          children: [
            _ltrField(claudeModel, 'Claude model'),
            _ltrField(claudeQuick, 'Claude quick model'),
            _ltrField(geminiModel, 'Gemini model'),
            _ltrField(geminiQuick, 'Gemini quick model'),
            const Muted('إذا ظهر أن النموذج غير موجود، ضع اسم نموذج حديث من موقع المزوّد.'),
          ],
        ),
        const Divider(height: 28),
        _switch('توفير البيانات', 'نموذج ذكاء اصطناعي أخف وردود أقصر: أسرع وأقل استهلاكًا للإنترنت', st.dataSaver, (v) => setState(() => st.dataSaver = v)),
        _label('حدّ يومي لطلبات الذكاء الاصطناعي'),
        Choice<int>(
          options: const [(0, 'بلا حدّ'), (20, '٢٠ طلبًا'), (50, '٥٠ طلبًا'), (100, '١٠٠ طلب')],
          value: st.aiDailyLimit,
          onChanged: (v) => setState(() => st.aiDailyLimit = v),
        ),
        Builder(builder: (context) {
          final s = AppScope.of(context);
          final m = s.aiMonth;
          return Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: MC.bg, borderRadius: BorderRadius.circular(14)),
              child: Text('اليوم: ${s.aiToday} طلبًا · هذا الشهر: ${m.$1} طلبًا (نحو ${m.$2 >= 1024 ? '${(m.$2 / 1024).toStringAsFixed(1)} ميغابايت' : '${m.$2} كيلوبايت'})',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          );
        }),
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Muted('الأفلام والقصص والأصوات محفوظة داخل التطبيق ولا تستهلك إنترنت؛ الاستهلاك كله من طلبات الذكاء الاصطناعي.', size: 12.5),
        ),
      ]),

      // ------------------------------------------------ البيانات
      _group(5, 'الحساب والمزامنة', 'حسابك والمزامنة ولوحة الإدارة', Icons.cloud_sync_rounded, MG.ocean, [
        const SyncCard(),
        const AdminEntry(),
      ]),
      _group(6, 'البيانات والتحديثات', 'التحديثات والأفلام بلا إنترنت والنسخ الاحتياطي', Icons.storage_rounded, MG.ink, [
        const UpdateCard(),
        const Divider(height: 28),
        const OfflineCard(),
        const Divider(height: 28),
        const Muted('كل بياناتك محفوظة على هذا الجهاز فقط. انسخها احتياطيًا لتنقلها إلى جهاز آخر.'),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            AppScope.of(context).lastExport.isEmpty
                ? 'لم تأخذ نسخة احتياطية بعد. ننصح بنسخة كل أسبوع.'
                : 'آخر نسخة احتياطية: ${AppScope.of(context).lastExport}',
            style: const TextStyle(color: MC.plum, fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => openPage(context, 'الخصوصية وبياناتك', const PrivacyScreen()),
            icon: const Icon(Icons.privacy_tip_rounded),
            label: const Tx('الخصوصية وبياناتك'),
          ),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: AppScope.read(context).exportData()));
                AppScope.read(context).markExported();
                snack(context, 'نُسخت بياناتك. الصقها في ملاحظة أو رسالة لنفسك لحفظها.');
              },
              icon: const Icon(Icons.backup_rounded),
              label: const Tx('نسخ احتياطي'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () async {
                final d = await Clipboard.getData('text/plain');
                if (!context.mounted) return;
                final ok = d?.text != null && AppScope.read(context).importData(d!.text!);
                snack(context, ok ? 'استُعيدت بياناتك بنجاح' : 'انسخ ملف النسخة الاحتياطية أولًا، ثم اضغط استعادة');
              },
              icon: const Icon(Icons.settings_backup_restore_rounded),
              label: const Tx('استعادة'),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _reset,
          style: OutlinedButton.styleFrom(foregroundColor: MC.bad, side: const BorderSide(color: MC.coralSoft, width: 1.5)),
          icon: const Icon(Icons.restart_alt_rounded),
          label: const Tx('مسح التقدّم والبدء من جديد'),
        ),
      ]),

    ];
    final titles = const [
      ('الملف الشخصي', 'الاسم والصورة والمستوى والهدف', Icons.person_rounded),
      ('الصوت والشرح', 'اللهجة والسرعة وأسلوب الشرح', Icons.record_voice_over_rounded),
      ('الخطة والتذكير', 'مدة الجلسة والتذكير', Icons.event_available_rounded),
      ('المظهر واللغة', 'لغة الواجهة وحجم الخط', Icons.palette_rounded),
      ('الذكاء الاصطناعي', 'المزوّد والمفتاح', Icons.auto_awesome_rounded),
      ('الحساب والمزامنة', 'حسابك والمزامنة', Icons.cloud_sync_rounded),
      ('البيانات والتحديثات', 'النسخ الاحتياطي والتحديثات', Icons.storage_rounded),
    ];
    final wide = _wide;
    final footer = [
      Center(child: Muted('Mada — الإصدار $appVersion', size: 12)),
      const SizedBox(height: 14),
      GradientButton(label: 'حفظ الإعدادات', icon: Icons.check_rounded, height: 56, onPressed: save),
    ];
    final profileCard = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF7B6CF6), Color(0xFF5B8CFF)]),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(children: [
        GestureDetector(onTap: () => AccountScreen.pickPhoto(context), child: UserAvatar(size: 52, profile: live ?? p)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name.text.trim().isEmpty ? 'متعلّم Mada' : name.text.trim(),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
            Text(levelAr[p.level] ?? '', style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
          ]),
        ),
      ]),
    );
    if (!wide) {
      return PageBody(padding: const EdgeInsets.fromLTRB(18, 12, 18, 40), children: [
        profileCard,
        const SizedBox(height: 16),
        ...groups,
        ...footer,
      ]);
    }
    // الحاسوب: قائمة جانبية + لوحة الإعدادات المختارة
    return Container(
      color: const Color(0xFFEFF1F6),
      padding: const EdgeInsets.all(20),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 300,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26), boxShadow: MS.soft),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Tx('الإعدادات', style: display(20)),
            const SizedBox(height: 12),
            profileCard,
            const SizedBox(height: 12),
            for (final (k, t) in titles.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Material(
                  color: sec == k ? MC.tealSoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => setState(() => sec = k),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: sec == k ? MC.teal : MC.bg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(t.$3, size: 20, color: sec == k ? Colors.white : MC.body),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(t.$1, style: TextStyle(fontWeight: FontWeight.w800, color: sec == k ? MC.teal : MC.ink)),
                            Text(t.$2, style: const TextStyle(color: MC.muted, fontSize: 11.5)),
                          ]),
                        ),
                        Icon(Icons.chevron_left_rounded, color: sec == k ? MC.teal : MC.muted),
                      ]),
                    ),
                  ),
                ),
              ),
          ]),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: ListView(children: [
            groups[sec.clamp(0, groups.length - 1).toInt()],
            ...footer,
          ]),
        ),
      ]),
    );
  }
}


// =====================================================================
// 🔒 الخصوصية وبياناتك
// =====================================================================
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  Widget _item(IconData i, String t, String d) => Panel(
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(i, color: MC.teal),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t, style: const TextStyle(fontWeight: FontWeight.w800, color: MC.ink)),
              const SizedBox(height: 4),
              Text(d, style: const TextStyle(height: 1.6, color: MC.body)),
            ]),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) => PageBody(children: [
        _item(Icons.phone_android_rounded, 'بياناتك على جهازك',
            'تقدّمك وكلماتك وملاحظاتك ونتائجك محفوظة على هذا الجهاز فقط، ولا تُرفع إلى أي خادم خاص بالتطبيق.'),
        _item(Icons.auto_awesome_rounded, 'ما يُرسل إلى الذكاء الاصطناعي',
            'عند التصحيح أو الشرح يُرسل النص الذي تكتبه أو تقوله (بعد تحويله إلى نص) إلى المزوّد الذي اخترته (Claude أو Gemini) باستخدام مفتاحك، ويخضع لسياسة خصوصية ذلك المزوّد. لا تكتب فيه بيانات حساسة.'),
        _item(Icons.mic_rounded, 'الميكروفون',
            'يُستخدم الميكروفون فقط حين تضغط زر التحدّث، ويحوّل نظام الجهاز كلامك إلى نص. لا يحفظ التطبيق تسجيلات صوتية.'),
        _item(Icons.key_rounded, 'مفاتيح الذكاء الاصطناعي', 'تُحفظ على جهازك فقط، ولا تُضمَّن في النسخة الاحتياطية.'),
        _item(Icons.backup_rounded, 'النسخ الاحتياطي والاستعادة',
            'زر «نسخ احتياطي» ينسخ بياناتك نصًّا يمكنك حفظه، و«استعادة» يعيدها على أي جهاز. احفظ نسخة كل أسبوع.'),
        _item(Icons.delete_forever_rounded, 'حذف بياناتك', 'من الإعدادات › البيانات › «مسح التقدّم». الحذف نهائي.'),
        _item(Icons.child_care_rounded, 'الصغار',
            'إذا استخدم التطبيقَ طفل، فليكن ذلك بإشراف وليّ الأمر، لأن بعض الأقسام ترسل النصوص إلى مزوّد الذكاء الاصطناعي.'),
      ]);
}


/// 🎛️ شخصية المدرّس ووضع عُسر القراءة
class PersonalizeCard extends StatelessWidget {
  const PersonalizeCard({super.key});
  static const personas = [
    ('friendly', 'ودود', '😊'),
    ('strict', 'صارم ودقيق', '🧐'),
    ('funny', 'مرح', '😄'),
    ('patient', 'صبور جدًا', '🤗'),
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Extras.I,
        builder: (context, _) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Tx('شخصية المدرّس (سُهيل)', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final (id, name, emoji) in personas)
              ChoiceChip(label: Text('$emoji ${tr(name)}'), selected: Extras.I.persona == id, onSelected: (_) => Extras.I.setPersona(id)),
          ]),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: Extras.I.dyslexia,
            onChanged: Extras.I.setDyslexia,
            title: const Tx('وضع عُسر القراءة'),
            subtitle: const Tx('خط أكبر ومسافات أوسع بين الحروف والأسطر لقراءة أسهل.'),
          ),
        ]),
      );
}
