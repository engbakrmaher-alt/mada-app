import 'dart:math';

/// يقارن الجملة الأصلية بإجابتك كلمة بكلمة (من غير ذكاء اصطناعي، فوري ومجاني).
class DiffResult {
  /// كل كلمة في الجملة الأصلية، ومعاها: اتقالت صح ولا لأ
  final List<(String, bool)> target;

  /// كلمات زيادة أو غلط في إجابتك
  final List<String> extra;

  /// من 0 لـ 1
  final double score;
  const DiffResult(this.target, this.extra, this.score);

  int get percent => (score * 100).round();
  List<String> get missed => [for (final t in target) if (!t.$2) t.$1];
}

String _norm(String w) => w.toLowerCase().replaceAll('’', "'").replaceAll(RegExp(r"[^a-z0-9']"), '');

List<String> _tokens(String s) => s.trim().split(RegExp(r'\s+')).where((w) => _norm(w).isNotEmpty).toList();

DiffResult compareText(String target, String answer) {
  final t = _tokens(target), a = _tokens(answer);
  final tn = t.map(_norm).toList(), an = a.map(_norm).toList();
  final n = tn.length, m = an.length;
  final dp = List.generate(n + 1, (_) => List.filled(m + 1, 0));
  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      dp[i][j] = tn[i] == an[j] ? dp[i + 1][j + 1] + 1 : max(dp[i + 1][j], dp[i][j + 1]);
    }
  }
  final okT = List.filled(n, false), okA = List.filled(m, false);
  var i = 0, j = 0;
  while (i < n && j < m) {
    if (tn[i] == an[j]) {
      okT[i] = true;
      okA[j] = true;
      i++;
      j++;
    } else if (dp[i + 1][j] >= dp[i][j + 1]) {
      i++;
    } else {
      j++;
    }
  }
  return DiffResult(
    [for (var k = 0; k < n; k++) (t[k], okT[k])],
    [for (var k = 0; k < m; k++) if (!okA[k]) a[k]],
    n == 0 ? 0 : dp[0][0] / n,
  );
}

// ------------------------------------------------------------------ حرفًا بحرف
/// مسافة التحرير بين كلمتين (عدد الحروف المختلفة)
int editDistance(String a, String b) {
  final x = _norm(a), y = _norm(b);
  final d = List.generate(x.length + 1, (i) => List.generate(y.length + 1, (j) => i == 0 ? j : (j == 0 ? i : 0)));
  for (var i = 1; i <= x.length; i++) {
    for (var j = 1; j <= y.length; j++) {
      d[i][j] = [d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + (x[i - 1] == y[j - 1] ? 0 : 1)].reduce(min);
    }
  }
  return d[x.length][y.length];
}

/// أقرب كلمة سمعها التطبيق إلى الكلمة المطلوبة (أو null إن لم يقترب شيء)
String? closestHeard(String target, String heard) {
  String? best;
  var bestD = 1 << 30;
  for (final w in _tokens(heard)) {
    final dd = editDistance(target, w);
    if (dd < bestD) {
      bestD = dd;
      best = w;
    }
  }
  if (best == null) return null;
  return bestD <= max(2, (_norm(target).length * 0.6).round()) ? best : null;
}

/// يلوّن حروف الكلمة المطلوبة: true = نُطق، false = ناقص أو مختلف
List<(String, bool)> letterDiff(String target, String? heard) {
  final t = _norm(target), h = _norm(heard ?? '');
  if (h.isEmpty) return [for (final c in t.split('')) (c, false)];
  final n = t.length, m = h.length;
  final dp = List.generate(n + 1, (_) => List.filled(m + 1, 0));
  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      dp[i][j] = t[i] == h[j] ? dp[i + 1][j + 1] + 1 : max(dp[i + 1][j], dp[i][j + 1]);
    }
  }
  final ok = List.filled(n, false);
  var i = 0, j = 0;
  while (i < n && j < m) {
    if (t[i] == h[j]) {
      ok[i] = true;
      i++;
      j++;
    } else if (dp[i + 1][j] >= dp[i][j + 1]) {
      i++;
    } else {
      j++;
    }
  }
  return [for (var k = 0; k < n; k++) (t[k], ok[k])];
}
