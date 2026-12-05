# يبدأ رفع المشروع من جديد بدون مفتاح التوقيع القديم
# التشغيل:  powershell -ExecutionPolicy Bypass -File fresh_git.ps1
Set-Location $PSScriptRoot
git push origin --delete v0.16.0
git tag -d v0.16.0
Remove-Item -Recurse -Force .git
git init
git branch -M main
git remote add origin https://github.com/engbakrmaher-alt/mada-app.git
git add -A
if (git ls-files keys) { Write-Host "STOP: keys folder is still tracked" -ForegroundColor Red; exit 1 }
git commit -m "Mada v0.16.0"
git push --force -u origin main
git tag v0.16.0
git push origin v0.16.0
Write-Host "Done. GitHub is building it now (about 10-15 minutes)." -ForegroundColor Green
