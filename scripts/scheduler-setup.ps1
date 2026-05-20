# scheduler-setup.ps1 - Register Windows Task Scheduler for auto-blog
# Run as Administrator

$BlogRoot = "$env:USERPROFILE\auto-blog"
$PipelineScript = Join-Path $BlogRoot "scripts\run-pipeline.bat"

$taskName = "AutoBlog-Pipeline"
$triggerTime = "03:00"

$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "ERROR: Run as Administrator" -ForegroundColor Red
    exit 1
}

Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue

$action = New-ScheduledTaskAction -Execute "cmd.exe" -Argument "/c `"$PipelineScript`"" -WorkingDirectory $BlogRoot
$trigger = New-ScheduledTaskTrigger -Daily -At $triggerTime
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Hours 4)

Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Settings $settings -Description "Auto-blog pipeline" -RunLevel Highest

Write-Host "Scheduled task registered: $taskName" -ForegroundColor Green
Write-Host "  Trigger: Daily at $triggerTime" -ForegroundColor Green
