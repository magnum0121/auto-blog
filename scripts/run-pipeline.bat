@echo off
REM run-pipeline.bat

cd /d "%~dp0.."

echo [%DATE% %TIME%] === Pipeline Start ===

echo [%DATE% %TIME%] Step 1: Collecting topics...
uv run scripts\collect-topics.py
if errorlevel 1 (
    echo [%DATE% %TIME%] ERROR: Topic collection failed
    exit /b 1
)

echo [%DATE% %TIME%] Step 2: Generating article...
pwsh -ExecutionPolicy Bypass -File scripts\generate-article.ps1
if errorlevel 1 (
    echo [%DATE% %TIME%] ERROR: Article generation failed
    exit /b 1
)

echo [%DATE% %TIME%] Step 3: Running quality check...
pwsh -ExecutionPolicy Bypass -File scripts\quality-check.ps1
if errorlevel 1 (
    echo [%DATE% %TIME%] Quality failed - regenerating...
    pwsh -ExecutionPolicy Bypass -File scripts\generate-article.ps1
    if errorlevel 1 (
        echo [%DATE% %TIME%] ERROR: Regeneration failed
        exit /b 1
    )
    pwsh -ExecutionPolicy Bypass -File scripts\quality-check.ps1
    if errorlevel 1 (
        echo [%DATE% %TIME%] ERROR: Regenerated also failed
        exit /b 1
    )
)

echo [%DATE% %TIME%] Step 4: Building and deploying...
call scriptsuild-and-deploy.bat
if errorlevel 1 (
    echo [%DATE% %TIME%] ERROR: Build/deploy failed
    exit /b 1
)

echo [%DATE% %TIME%] === Pipeline Complete ===
