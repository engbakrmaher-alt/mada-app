# يجعل الأفلام تعمل على هذا الكمبيوتر فورًا (بلا إنترنت وقبل الرفع على GitHub)
# التشغيل:  powershell -ExecutionPolicy Bypass -File films_local.ps1
Set-Location $PSScriptRoot
$films = Join-Path $PSScriptRoot "films"
New-Item -ItemType Directory -Force -Path $films | Out-Null
Get-ChildItem (Join-Path $PSScriptRoot "assets\videos") -Filter "film*.mp4" -ErrorAction SilentlyContinue | Move-Item -Destination $films -Force
$local = Join-Path $env:APPDATA "com.lisan\lisan\films"
New-Item -ItemType Directory -Force -Path $local | Out-Null
Copy-Item (Join-Path $films "film*.mp4") $local -Force
Write-Host ("Done: " + (Get-ChildItem $local -Filter "film*.mp4").Count + " films ready in " + $local) -ForegroundColor Green
