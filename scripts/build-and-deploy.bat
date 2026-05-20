@echo off
REM build-and-deploy.bat

cd /d "%~dp0.."

echo [%DATE% %TIME%] Starting Hugo build...
C:\Users\go-suzuki\AppData\Local\bin\hugo.exe --minify -d docs
if errorlevel 1 (
    echo [%DATE% %TIME%] ERROR: Hugo build failed
    exit /b 1
)
echo [%DATE% %TIME%] Hugo build successful

echo [%DATE% %TIME%] Committing...
git add -A
git diff --cached --quiet
if errorlevel 1 (
    git commit -m "auto: new article %DATE%"
    echo [%DATE% %TIME%] Committed
) else (
    echo [%DATE% %TIME%] No changes
    exit /b 0
)

echo [%DATE% %TIME%] Pushing...
git push
if errorlevel 1 (
    echo [%DATE% %TIME%] ERROR: push failed
    exit /b 1
)
echo [%DATE% %TIME%] Deploy complete
