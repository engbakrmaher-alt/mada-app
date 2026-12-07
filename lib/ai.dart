import 'dart:async';
import 'dart:convert';

import 'extras.dart';
import 'package:http/http.dart' as http;

import 'state.dart';

class AiError implements Exception {
  final String messageAr;
  AiError(this.messageAr);
  @override
  String toString() => messageAr;
}

/// الكلام مع الذكاء الاصطناعي. بيشتغل مع Claude أو Gemini حسب الإعدادات.
class AiService {
  final AppSettings settings;
  AiService(this.settings);

  /// يُستدعى بعد كل طلب ناجح بحجم المرسَل والمستقبَل (بالبايت)
  static void Function(int up, int down)? onUsage;

  /// يرجع false إذا بلغ المستخدم حدّه اليومي من الطلبات
  static bool Function()? allowed;

  /// يبعت الطلب ويرجّع JSON (Map أو List).
  Future<dynamic> askJson(String prompt, {bool quick = false, List<int>? image, String mime = 'image/jpeg'}) async {
    final text = await ask(prompt, quick: quick, image: image, mime: mime);
    try {
      return parseJson(text);
    } catch (_) {
      throw AiError('وصل الرد بشكل غير متوقع. حاول مرة أخرى.');
    }
  }

  /// يرسل الطلب، ويعيد المحاولة تلقائيًا إذا كان الخادم مزدحمًا (503/500/429)،
  /// ثم يجرّب النموذج الآخر (السريع ↔ الأساسي) قبل أن يُظهر خطأ.
  Future<String> ask(String prompt, {bool quick = false, List<int>? image, String mime = 'image/jpeg'}) async {
    final useGemini = settings.provider == 'gemini';
    final key = (useGemini ? settings.geminiKey : settings.claudeKey).trim();
    if (key.isEmpty) {
      throw AiError(useGemini
          ? 'أضف مفتاح Gemini أولًا من «الإعدادات».'
          : 'أضف مفتاح Claude أولًا من «الإعدادات».');
    }
    if (allowed != null && !allowed!()) {
      throw AiError('بلغت الحدّ اليومي لطلبات الذكاء الاصطناعي الذي ضبطته. يمكنك تغييره من «الإعدادات» ثم «البيانات والجودة».');
    }
    // توفير البيانات: النموذج الخفيف دائمًا
    if (settings.dataSaver) quick = true;
    prompt = Extras.I.personaPrompt + prompt; // شخصية المدرّس التي اختارها المتعلّم
    final plan = settings.dataSaver ? [true, true] : [quick, quick, !quick];
    AiError? last;
    for (var i = 0; i < plan.length; i++) {
      if (i > 0) await Future.delayed(Duration(milliseconds: 700 * i));
      try {
        return await _once(prompt, plan[i], useGemini, key, image, mime);
      } on _Busy catch (e) {
        last = e.error;
      }
    }
    throw last ?? AiError('الخادم مزدحم الآن. حاول مجددًا بعد دقيقة.');
  }

  static bool _thinkingOff = true; // نطفئ «التفكير» لتسريع الردود، ونتراجع إن لم يدعمه النموذج

  Future<String> _once(String prompt, bool quick, bool useGemini, String key, List<int>? image, String mime) async {
    final img64 = image == null ? null : base64Encode(image);
    late http.Response res;
    try {
      if (useGemini) {
        final model = quick ? settings.geminiQuickModel : settings.geminiModel;
        final url = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent');
        final gen = <String, dynamic>{'responseMimeType': 'application/json', 'temperature': 1.0};
        // التفكير الطويل يبطئ الرد كثيرًا (قد يصل لدقيقة)؛ نطفئه دائمًا لسرعة الدروس
        final think = _thinkingOff;
        if (think) {
          gen['thinkingConfig'] = model.contains('2.5') ? {'thinkingBudget': 0} : {'thinkingLevel': 'low'};
        }
        Future<http.Response> post(Map g) => http
            .post(url,
                headers: {'content-type': 'application/json', 'x-goog-api-key': key},
                body: jsonEncode({
                  'contents': [
                    {
                      'role': 'user',
                      'parts': [
                        if (img64 != null)
                          {
                            'inline_data': {'mime_type': mime, 'data': img64}
                          },
                        {'text': prompt}
                      ]
                    }
                  ],
                  'generationConfig': g,
                }))
            .timeout(const Duration(seconds: 60));
        res = await post(gen);
        if (think && res.statusCode == 400) {
          // النموذج لا يدعم إعداد التفكير: نلغيه ونعيد الطلب
          _thinkingOff = false;
          gen.remove('thinkingConfig');
          res = await post(gen);
        }
      } else {
        res = await http
            .post(Uri.parse('https://api.anthropic.com/v1/messages'),
                headers: {
                  'content-type': 'application/json',
                  'x-api-key': key,
                  'anthropic-version': '2023-06-01',
                  // مطلوبة فقط عند تشغيل التطبيق في المتصفح
                  'anthropic-dangerous-direct-browser-access': 'true',
                },
                body: jsonEncode({
                  'model': quick ? settings.claudeQuickModel : settings.claudeModel,
                  'max_tokens': settings.dataSaver ? 1800 : 3000,
                  'messages': [
                    {
                      'role': 'user',
                      'content': img64 == null
                          ? prompt
                          : [
                              {
                                'type': 'image',
                                'source': {'type': 'base64', 'media_type': mime, 'data': img64}
                              },
                              {'type': 'text', 'text': prompt},
                            ],
                    }
                  ],
                }))
            .timeout(const Duration(seconds: 60));
      }
    } on TimeoutException {
      throw _Busy(AiError('تأخر الرد كثيرًا. تأكد من اتصالك بالإنترنت وحاول مجددًا.'));
    } catch (_) {
      throw AiError('تعذّر الوصول إلى الخادم. تأكد من اتصالك بالإنترنت.');
    }

    final code = res.statusCode;
    if (code == 401 || code == 403) throw AiError('المفتاح غير صحيح أو غير مفعّل. راجعه في الإعدادات.');
    if (code == 404) throw AiError('اسم النموذج غير موجود. غيّره من «الإعدادات» ثم «إعدادات متقدمة».');
    if (code == 429) throw _Busy(AiError('وصلت إلى حدّ الطلبات المسموح به الآن. انتظر دقيقة ثم حاول مجددًا.'));
    if (code >= 500 || code == 529) throw _Busy(AiError('الخادم مزدحم الآن. حاول مجددًا بعد دقيقة.'));
    if (code >= 400) throw AiError('تعذّر إتمام الطلب ($code). حاول مجددًا.');

    onUsage?.call(utf8.encode(prompt).length + (img64?.length ?? 0), res.bodyBytes.length);
    final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map;
    if (useGemini) {
      final c = (body['candidates'] as List?) ?? [];
      if (c.isEmpty) throw _Busy(AiError('لم يصل رد. حاول مرة أخرى.'));
      final parts = ((c.first as Map)['content'] as Map?)?['parts'] as List? ?? [];
      final out = parts.whereType<Map>().where((p) => p['thought'] != true).map((p) => '${p['text'] ?? ''}').join();
      if (out.trim().isEmpty) throw _Busy(AiError('لم يصل رد. حاول مرة أخرى.'));
      return out;
    }
    final content = (body['content'] as List?) ?? [];
    return content
        .whereType<Map>()
        .where((b) => b['type'] == 'text')
        .map((b) => '${b['text'] ?? ''}')
        .join();
  }
}

/// خطأ مؤقت يستحق إعادة المحاولة
class _Busy implements Exception {
  final AiError error;
  _Busy(this.error);
}

/// يطلّع الـ JSON من الرد حتى لو جاي جوه ```json أو قبله كلام.
dynamic parseJson(String t) {
  var s = t.trim();
  final a = s.indexOf('{');
  final b = s.indexOf('[');
  int start;
  if (a < 0) {
    start = b;
  } else if (b < 0) {
    start = a;
  } else {
    start = a < b ? a : b;
  }
  final endObj = s.lastIndexOf('}');
  final endArr = s.lastIndexOf(']');
  final end = endObj > endArr ? endObj : endArr;
  if (start < 0 || end < start) throw const FormatException('no json');
  s = s.substring(start, end + 1);
  return jsonDecode(s);
}
