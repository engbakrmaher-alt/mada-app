# Lisan - one-time setup. Run from this folder:
#   powershell -ExecutionPolicy Bypass -File setup.ps1
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  Write-Host "Flutter is not installed or not on PATH. See README_AR.md step 1." -ForegroundColor Red
  exit 1
}

Write-Host "1/3 Creating platform folders (android, ios, windows, web)..." -ForegroundColor Cyan
flutter create --project-name lisan --org com.lisan --platforms=android,ios,windows,web .

# الأفلام لم تعد داخل التطبيق: تُنقل إلى فولدر films (يُرفع على GitHub ويُشغَّل من هناك)
$films = Join-Path $PSScriptRoot "films"
New-Item -ItemType Directory -Force -Path $films | Out-Null
Get-ChildItem (Join-Path $PSScriptRoot "assets/videos") -Filter "film*.mp4" -ErrorAction SilentlyContinue | Move-Item -Destination $films -Force
# على هذا الكمبيوتر: نسخة محلية من الأفلام تعمل فورًا بلا إنترنت
if ($env:APPDATA -and (Test-Path $films)) {
  $local = Join-Path $env:APPDATA "com.lisan\lisan\films"
  New-Item -ItemType Directory -Force -Path $local | Out-Null
  Get-ChildItem $films -Filter "film*.mp4" | ForEach-Object {
    $dst = Join-Path $local $_.Name
    if (-not (Test-Path $dst)) { Copy-Item $_.FullName $dst }
  }
}

Write-Host "2/3 Downloading packages..." -ForegroundColor Cyan
flutter pub get

Write-Host "3/3 Adding microphone + speech permissions for Android..." -ForegroundColor Cyan
$m = Join-Path $PSScriptRoot "android/app/src/main/AndroidManifest.xml"
if (Test-Path $m) {
  $x = [IO.File]::ReadAllText($m)
  if ($x -notmatch "RECORD_AUDIO") {
    $perms = "`n    <uses-permission android:name=`"android.permission.INTERNET`"/>`n    <uses-permission android:name=`"android.permission.RECORD_AUDIO`"/>"
    $re = [regex]"(<manifest[^>]*>)"
    $x = $re.Replace($x, "`$1$perms", 1)
    $q = "        <intent><action android:name=`"android.speech.RecognitionService`"/></intent>`n        <intent><action android:name=`"android.intent.action.TTS_SERVICE`"/></intent>`n"
    if ($x -match "</queries>") {
      $x = $x.Replace("</queries>", "$q    </queries>")
    } else {
      $x = $x.Replace("</manifest>", "    <queries>`n$q    </queries>`n</manifest>")
    }
    [IO.File]::WriteAllText($m, $x)
  }
}

$p = Join-Path $PSScriptRoot "ios/Runner/Info.plist"
if (Test-Path $p) {
  $x = [IO.File]::ReadAllText($p)
  if ($x -notmatch "NSMicrophoneUsageDescription") {
    $add = "`t<key>NSMicrophoneUsageDescription</key>`n`t<string>Lisan uses the microphone so you can practise speaking English.</string>`n`t<key>NSSpeechRecognitionUsageDescription</key>`n`t<string>Lisan turns your speech into text to correct it.</string>`n</dict>`n</plist>"
    $x = $x -replace "</dict>\s*</plist>\s*$", $add
    [IO.File]::WriteAllText($p, $x)
  }
}


Write-Host "Extra: enabling daily reminders (notifications) for Android..." -ForegroundColor Cyan
$m = Join-Path $PSScriptRoot "android/app/src/main/AndroidManifest.xml"
if (Test-Path $m) {
  $x = [IO.File]::ReadAllText($m)
  if ($x -notmatch "POST_NOTIFICATIONS") {
    $re = [regex]"(<manifest[^>]*>)"
    $x = $re.Replace($x, "`$1`n    <uses-permission android:name=`"android.permission.POST_NOTIFICATIONS`"/>`n    <uses-permission android:name=`"android.permission.RECEIVE_BOOT_COMPLETED`"/>", 1)
  }
  if ($x -notmatch "ScheduledNotificationReceiver") {
    $r = "        <receiver android:exported=`"false`" android:name=`"com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver`" />`n" +
         "        <receiver android:exported=`"false`" android:name=`"com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver`">`n" +
         "            <intent-filter>`n                <action android:name=`"android.intent.action.BOOT_COMPLETED`"/>`n                <action android:name=`"android.intent.action.MY_PACKAGE_REPLACED`"/>`n            </intent-filter>`n        </receiver>`n"
    $x = $x.Replace("</application>", "$r    </application>")
  }
  [IO.File]::WriteAllText($m, $x)
}
foreach ($g in @("android/app/build.gradle.kts", "android/app/build.gradle")) {
  $gp = Join-Path $PSScriptRoot $g
  if (-not (Test-Path $gp)) { continue }
  $x = [IO.File]::ReadAllText($gp)
  if ($x -match "desugar") { break }
  $kts = $g.EndsWith(".kts")
  $flag = $(if ($kts) { "isCoreLibraryDesugaringEnabled = true" } else { "coreLibraryDesugaringEnabled true" })
  $dep = $(if ($kts) { "coreLibraryDesugaring(`"com.android.tools:desugar_jdk_libs:2.1.4`")" } else { "coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'" })
  $re = [regex]"compileOptions\s*\{"
  $x = $re.Replace($x, "compileOptions {`n        $flag", 1)
  if ($x -match "(?m)^dependencies\s*\{") {
    $re2 = [regex]"(?m)^dependencies\s*\{"
    $x = $re2.Replace($x, "dependencies {`n    $dep", 1)
  } else {
    $x += "`ndependencies {`n    $dep`n}`n"
  }
  [IO.File]::WriteAllText($gp, $x)
  break
}

Write-Host "Extra: in-app updates + a fixed signing key (so updates install over the old app)..." -ForegroundColor Cyan
$m = Join-Path $PSScriptRoot "android/app/src/main/AndroidManifest.xml"
if (Test-Path $m) {
  $x = [IO.File]::ReadAllText($m)
  if ($x -notmatch "REQUEST_INSTALL_PACKAGES") {
    $re = [regex]"(<manifest[^>]*>)"
    $x = $re.Replace($x, "`$1`n    <uses-permission android:name=`"android.permission.REQUEST_INSTALL_PACKAGES`"/>", 1)
    [IO.File]::WriteAllText($m, $x)
  }
}
$kp = Join-Path $PSScriptRoot "keys/key.properties"
if (Test-Path $kp) {
  $props = @{}
  foreach ($line in [IO.File]::ReadAllLines($kp)) { if ($line -match "^\s*([^=]+)=(.*)$") { $props[$matches[1].Trim()] = $matches[2].Trim() } }
  foreach ($g in @("android/app/build.gradle.kts", "android/app/build.gradle")) {
    $gp = Join-Path $PSScriptRoot $g
    if (-not (Test-Path $gp)) { continue }
    $x = [IO.File]::ReadAllText($gp)
    if ($x -match "keys/mada.jks") { break }
    if ($g.EndsWith(".kts")) {
      $sc = "    signingConfigs {`n        getByName(`"debug`") {`n            storeFile = file(`"../../keys/mada.jks`")`n            storePassword = `"$($props.storePassword)`"`n            keyAlias = `"$($props.keyAlias)`"`n            keyPassword = `"$($props.keyPassword)`"`n        }`n    }`n"
    } else {
      $sc = "    signingConfigs {`n        debug {`n            storeFile file('../../keys/mada.jks')`n            storePassword '$($props.storePassword)'`n            keyAlias '$($props.keyAlias)'`n            keyPassword '$($props.keyPassword)'`n        }`n    }`n"
    }
    $re = [regex]"(?m)^android\s*\{\s*\n"
    $x = $re.Replace($x, "android {`n$sc", 1)
    [IO.File]::WriteAllText($gp, $x)
    break
  }
}

Write-Host "Extra: 'word of the day' home-screen widget for Android..." -ForegroundColor Cyan
# قواعد R8 حتى لا يُحذف ما يحتاجه أندرويد عند التشغيل
$appDir = Join-Path $PSScriptRoot "android/app"
if (Test-Path $appDir) { Copy-Item (Join-Path $PSScriptRoot "native/android/proguard-rules.pro") $appDir -Force }
$main = Join-Path $PSScriptRoot "android/app/src/main"
if (Test-Path $main) {
  $kt = Join-Path $main "kotlin/com/lisan/lisan"
  New-Item -ItemType Directory -Force -Path $kt | Out-Null
  Copy-Item (Join-Path $PSScriptRoot "native/android/kotlin/*.kt") $kt -Force
  foreach ($d in @("layout", "xml", "drawable", "values")) {
    $dst = Join-Path $main "res/$d"
    New-Item -ItemType Directory -Force -Path $dst | Out-Null
    Copy-Item (Join-Path $PSScriptRoot "native/android/res/$d/*") $dst -Force
  }
  $m = Join-Path $main "AndroidManifest.xml"
  $x = [IO.File]::ReadAllText($m)
  if ($x -notmatch "WordWidgetProvider") {
    $r = "        <receiver android:name=`".WordWidgetProvider`" android:exported=`"false`">`n" +
         "            <intent-filter><action android:name=`"android.appwidget.action.APPWIDGET_UPDATE`"/></intent-filter>`n" +
         "            <meta-data android:name=`"android.appwidget.provider`" android:resource=`"@xml/word_widget_info`"/>`n" +
         "        </receiver>`n"
    $x = $x.Replace("</application>", "$r    </application>")
    [IO.File]::WriteAllText($m, $x)
  }
  # ويدجيت Mada الشامل (4×2)
  $x = [IO.File]::ReadAllText($m)
  if ($x -notmatch "MadaWidgetProvider") {
    $r = "        <receiver android:name=`".MadaWidgetProvider`" android:exported=`"false`" android:label=`"Mada`">`n" +
         "            <intent-filter>`n" +
         "                <action android:name=`"android.appwidget.action.APPWIDGET_UPDATE`"/>`n" +
         "                <action android:name=`"com.lisan.lisan.MADA_NEXT`"/>`n" +
         "                <action android:name=`"com.lisan.lisan.MADA_ANSWER`"/>`n" +
         "            </intent-filter>`n" +
         "            <meta-data android:name=`"android.appwidget.provider`" android:resource=`"@xml/mada_widget_info`"/>`n" +
         "        </receiver>`n"
    $x = $x.Replace("</application>", "$r    </application>")
    [IO.File]::WriteAllText($m, $x)
  }
}

Write-Host ""
Write-Host "Done. Run the app:" -ForegroundColor Green
Write-Host "  flutter run -d windows    (desktop)"
Write-Host "  flutter run -d chrome     (browser, quickest)"
Write-Host "  flutter run               (phone connected by USB)"
