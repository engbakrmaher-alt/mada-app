# يرفع آخر التعديلات ويعيد بناء نفس الإصدار على GitHub
# التشغيل:  powershell -ExecutionPolicy Bypass -File republish.ps1
Set-Location $PSScriptRoot
$v = (Select-String -Path pubspec.yaml -Pattern '^version:\s*([0-9.]+)').Matches[0].Groups[1].Value
git add -A
if (git ls-files keys) { Write-Host "STOP: keys folder is tracked" -ForegroundColor Red; exit 1 }
git commit -m "Fix build scripts"
git push
git push origin --delete "v$v"
git tag -f "v$v"
git push origin "v$v"
Write-Host "Done. GitHub is rebuilding v$v now (about 10-15 minutes)." -ForegroundColor Green
