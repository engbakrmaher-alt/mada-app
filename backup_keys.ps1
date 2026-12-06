# نسخة احتياطية من مفتاح التوقيع في «المستندات» (انسخها بعد ذلك إلى فلاشة أو درايف)
# التشغيل:  powershell -ExecutionPolicy Bypass -File backup_keys.ps1
Set-Location $PSScriptRoot
$docs = [Environment]::GetFolderPath("MyDocuments")
$dst = Join-Path $docs ("Mada-keys-" + (Get-Date -Format "yyyy-MM-dd") + ".zip")
Compress-Archive -Path "keys\*" -DestinationPath $dst -Force
Write-Host "Saved: $dst" -ForegroundColor Green
Write-Host "Copy it to a USB stick or Google Drive. Never share it." -ForegroundColor Cyan
