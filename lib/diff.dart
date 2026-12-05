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
