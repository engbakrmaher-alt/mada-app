# ينشر إصدارًا جديدًا على GitHub، فيبني GitHub النسخ تلقائيًا ويصل التحديث للجميع
# التشغيل (مع رقم الإصدار الجديد، ويُعدَّل في الملفين وحده):
#   powershell -ExecutionPolicy Bypass -File publish.ps1 -Version 0.17.0
# نسخة تجريبية لا تصل إلا لمن فعّل «استقبل النسخ التجريبية»:
#   powershell -ExecutionPolicy Bypass -File publish.ps1 -Version 0.18.0-beta.1
param([string]$Version = "")
Set-Location $PSScriptRoot

if ($Version -ne "") {
  if ($Version -notmatch '^\d+\.\d+\.\d+(-[A-Za-z]+\.\d+)?$') { Write-Host "Use a version like 0.17.0 or 0.18.0-beta.1" -ForegroundColor Red; exit 1 }
  $pub = [IO.File]::ReadAllText("pubspec.yaml")
  $m = [regex]::Match($pub, '(?m)^version:\s*[^\s+]+\+(\d+)')
  $build = if ($m.Success) { [int]$m.Groups[1].Value + 1 } else { 1 }
  $pub = [regex]::Replace($pub, '(?m)^version:.*$', "version: $Version+$build")
  [IO.File]::WriteAllText("pubspec.yaml", $pub)
  $up = [IO.File]::ReadAllText("lib/updater.dart")
  $up = [regex]::Replace($up, "const appVersion = '[^']*';", "const appVersion = '$Version';")
  [IO.File]::WriteAllText("lib/updater.dart", $up)
  Write-Host "Version set to $Version (build $build)" -ForegroundColor Cyan
}

$v = (Select-String -Path pubspec.yaml -Pattern '^version:\s*([0-9A-Za-z.\-]+)').Matches[0].Groups[1].Value
$code = (Select-String -Path lib/updater.dart -Pattern "appVersion = '([^']+)'").Matches[0].Groups[1].Value
if ($v -ne $code) { Write-Host "Version mismatch: pubspec=$v updater.dart=$code" -ForegroundColor Red; exit 1 }
if (git tag -l "v$v") { Write-Host "v$v was already published. Use a new number: publish.ps1 -Version x.y.z" -ForegroundColor Red; exit 1 }

git add -A
if (git ls-files keys) { Write-Host "STOP: keys folder is tracked" -ForegroundColor Red; exit 1 }
git commit -m "Mada v$v"
git push
git tag "v$v"
git push origin "v$v"
Write-Host "Published v$v. GitHub is building it now (about 10-15 minutes)." -ForegroundColor Green
