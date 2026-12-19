$ErrorActionPreference = 'Stop'
$taskName = 'MarshHeros-ContextWatch'
$project = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..')).Path
$folder = Join-Path $env:LOCALAPPDATA 'MarshHeros\ContextWatch'
$watch = Join-Path $folder 'watch.py'
$python = (Get-Command pythonw.exe -CommandType Application | Select-Object -First 1).Source
$user = [Security.Principal.WindowsIdentity]::GetCurrent().Name
$existing = Get-ScheduledTask -TaskName $taskName -TaskPath '\' -ErrorAction SilentlyContinue
if ($existing -and $existing.Actions.Arguments -notlike "*$watch*") {
    throw "Refusing to replace an unrelated task: $taskName"
}

# Run the installed snapshot, never code from a future checkout.
New-Item -Path $folder -ItemType Directory -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'watch.py') -Destination $watch -Force
$action = New-ScheduledTaskAction -Execute $python -WorkingDirectory $folder -Argument (
    '-I -B -X utf8 "{0}" "{1}"' -f $watch, $project
)
$trigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(5) -RepetitionInterval (New-TimeSpan -Minutes 5)
$principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited
$options = @{
    StartWhenAvailable = $true
    AllowStartIfOnBatteries = $true
    DontStopIfGoingOnBatteries = $true
    MultipleInstances = 'IgnoreNew'
    ExecutionTimeLimit = New-TimeSpan -Minutes 3
}
$settings = New-ScheduledTaskSettingsSet @options
Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Description 'Local Codex context usage alerts for MarshHeros (5 min)' -Force | Out-Null
Start-ScheduledTask -TaskName $taskName
