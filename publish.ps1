# ينشر إصدارًا جديدًا على GitHub: يرفع الكود ثم يضع وسم الإصدار، فيبني GitHub النسخ تلقائيًا
# التشغيل:  powershell -ExecutionPolicy Bypass -File publish.ps1
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
$v = (Select-String -Path pubspec.yaml -Pattern '^version:\s*([0-9.]+)').Matches[0].Groups[1].Value
$code = (Select-String -Path lib\updater.dart -Pattern "appVersion = '([0-9.]+)'").Matches[0].Groups[1].Value
if ($v -ne $code) { Write-Host "Version mismatch: pubspec=$v updater.dart=$code" -ForegroundColor Red; exit 1 }
git add -A
git commit -m "Mada v$v" 2>$null
git push
git tag "v$v"
git push origin "v$v"
Write-Host "Published v$v. GitHub is building it now (about 10-15 minutes)." -ForegroundColor Green
