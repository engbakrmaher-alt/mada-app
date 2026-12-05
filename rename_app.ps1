# يغيّر اسم التطبيق الظاهر على الهاتف إلى «مدى»
# التشغيل: powershell -ExecutionPolicy Bypass -File rename_app.ps1
$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)
$name = '&#1605;&#1583;&#1609;'   # = مدى

$m = 'android\app\src\main\AndroidManifest.xml'
if (Test-Path $m) {
  $t = [IO.File]::ReadAllText($m)
  $t = [regex]::Replace($t, 'android:label="[^"]*"', ('android:label="' + $name + '"'))
  [IO.File]::WriteAllText((Resolve-Path $m), $t, $utf8)
  Write-Host 'Android: OK'
}

$p = 'ios\Runner\Info.plist'
if (Test-Path $p) {
  $t = [IO.File]::ReadAllText($p)
  $t = [regex]::Replace($t, '(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)', ('${1}' + $name + '${2}'))
  $t = [regex]::Replace($t, '(<key>CFBundleName</key>\s*<string>)[^<]*(</string>)', '${1}Mada${2}')
  [IO.File]::WriteAllText((Resolve-Path $p), $t, $utf8)
  Write-Host 'iOS: OK'
}

$w = 'web\index.html'
if (Test-Path $w) {
  $t = [IO.File]::ReadAllText($w)
  $t = [regex]::Replace($t, '<title>[^<]*</title>', '<title>Mada</title>')
  $t = [regex]::Replace($t, 'content="lisan"', 'content="Mada"')
  [IO.File]::WriteAllText((Resolve-Path $w), $t, $utf8)
}
$j = 'web\manifest.json'
if (Test-Path $j) {
  $t = [IO.File]::ReadAllText($j)
  $t = [regex]::Replace($t, '"(name|short_name)":\s*"[^"]*"', '"$1": "Mada"')
  [IO.File]::WriteAllText((Resolve-Path $j), $t, $utf8)
  Write-Host 'Web: OK'
}

$c = 'windows\runner\main.cpp'
if (Test-Path $c) {
  $t = [IO.File]::ReadAllText($c)
  $t = $t.Replace('L"lisan"', 'L"Mada"')
  [IO.File]::WriteAllText((Resolve-Path $c), $t, $utf8)
  Write-Host 'Windows: OK'
}
Write-Host 'Done: the app is now called Mada'
