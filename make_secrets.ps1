# يجهّز قيمتي «الأسرار» لمفتاح توقيع أندرويد، وينسخ كل واحدة للحافظة بدورها
# التشغيل:  powershell -ExecutionPolicy Bypass -File make_secrets.ps1
Set-Location $PSScriptRoot
$jks = Join-Path $PSScriptRoot "keys\mada.jks"
$kp = Join-Path $PSScriptRoot "keys\key.properties"
if (-not (Test-Path $jks)) { Write-Host "keys\mada.jks not found" -ForegroundColor Red; exit 1 }
[Convert]::ToBase64String([IO.File]::ReadAllBytes($jks)) | Set-Clipboard
Write-Host "1) Copied. In GitHub: New repository secret -> Name: ANDROID_KEYSTORE_B64 -> paste -> Add secret" -ForegroundColor Green
Read-Host "Press Enter when done"
Get-Content $kp -Raw | Set-Clipboard
Write-Host "2) Copied. New repository secret -> Name: ANDROID_KEY_PROPERTIES -> paste -> Add secret" -ForegroundColor Green
Write-Host "Done. Keep the 'keys' folder safe (back it up); never share it." -ForegroundColor Cyan
