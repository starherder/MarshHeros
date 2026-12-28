[CmdletBinding()]
param(
    [string]$Root = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..\..')).Path,
    [int]$ImportTimeoutMs = 300000,
    [int]$SmokeTimeoutMs = 300000
)

# Formal-project acceptance requested by the producer after the local Godot 4.8
# compatibility patch is installed. Only Godot's own generated caches/UID files
# and the already-installed plugin files may change under game/.
$ErrorActionPreference = 'Stop'
$reports = $PSScriptRoot
$game = Join-Path $Root 'game'
$engine = Join-Path $Root '.godot_v4.8\Godot_v4.8-stable_win64_console.exe'
if (-not (Test-Path -LiteralPath $engine -PathType Leaf)) { throw "Missing engine: $engine" }
if (-not (Test-Path -LiteralPath (Join-Path $game 'project.godot') -PathType Leaf)) { throw "Missing game project: $game" }
Set-Location -LiteralPath $Root

function Save-GitState([string]$stem) {
    # Git's LF/CRLF advice on stderr is not a failure; keep the machine-readable outputs.
    $previousPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    git status --short --branch 2>$null | Set-Content -LiteralPath (Join-Path $reports "$stem.git_status.txt") -Encoding UTF8
    git diff --stat 2>$null | Set-Content -LiteralPath (Join-Path $reports "$stem.git_diff_stat.txt") -Encoding UTF8
    git diff --name-only 2>$null | Set-Content -LiteralPath (Join-Path $reports "$stem.git_diff_names.txt") -Encoding UTF8
    $ErrorActionPreference = $previousPreference
}

function Get-GameManifest {
    Get-ChildItem -LiteralPath $game -Recurse -Force -File |
        Where-Object { $_.FullName -notmatch '\\\.godot\\' } |
        Sort-Object FullName |
        ForEach-Object {
            $relative = $_.FullName.Substring($Root.Length + 1).Replace('\', '/')
            $hash = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
            "$hash`t$($_.Length)`t$relative"
        }
}

function Invoke-GodotStep {
    param([string]$Name, [string[]]$GodotArgs, [int]$TimeoutMs, [string]$Summary)
    $stdout = Join-Path $reports "$Name.stdout.log"
    $stderr = Join-Path $reports "$Name.stderr.log"
    Remove-Item -LiteralPath $stdout,$stderr -Force -ErrorAction SilentlyContinue
    $quoted = $GodotArgs | ForEach-Object {
        if ($_ -match '[\s"]') { '"' + ($_ -replace '"', '\"') + '"' } else { $_ }
    }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $engine
    $psi.Arguments = ($quoted -join ' ')
    $psi.WorkingDirectory = $Root
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = New-Object System.Text.UTF8Encoding($false)
    $psi.StandardErrorEncoding = New-Object System.Text.UTF8Encoding($false)
    $process = New-Object System.Diagnostics.Process
    $process.StartInfo = $psi
    [void]$process.Start()
    $outTask = $process.StandardOutput.ReadToEndAsync()
    $errTask = $process.StandardError.ReadToEndAsync()
    $timedOut = $false
    if (-not $process.WaitForExit($TimeoutMs)) {
        try { $process.Kill() } catch {}
        $timedOut = $true
    } else {
        $process.WaitForExit()
    }
    [System.IO.File]::WriteAllText($stdout, $outTask.Result, (New-Object System.Text.UTF8Encoding($false)))
    [System.IO.File]::WriteAllText($stderr, $errTask.Result, (New-Object System.Text.UTF8Encoding($false)))
    $result = if ($timedOut) { "$Name exit=TIMEOUT after ${TimeoutMs}ms" } else { "$Name exit=$($process.ExitCode)" }
    Write-Output $result
    Add-Content -LiteralPath $Summary -Encoding UTF8 -Value $result
}

$summary = Join-Path $reports 'run_results.txt'
Remove-Item -LiteralPath $summary -Force -ErrorAction SilentlyContinue
Save-GitState 'preimport'
$before = @(Get-GameManifest)
$before | Set-Content -LiteralPath (Join-Path $reports 'preimport_game_sha256.tsv') -Encoding UTF8
Add-Content -LiteralPath $summary -Encoding UTF8 -Value "Pre-import game files: $($before.Count)"

$importArgs = @(
    '--headless', '--editor', '--path', $game, '--import',
    '--log-file', (Join-Path $reports 'import.godot.log')
)
Invoke-GodotStep -Name 'import' -GodotArgs $importArgs -TimeoutMs $ImportTimeoutMs -Summary $summary

$smokeArgs = @(
    '--headless', '--editor', '--path', $game, '--quit-after', '60',
    '--log-file', (Join-Path $reports 'editor_exit.godot.log')
)
Invoke-GodotStep -Name 'editor_exit' -GodotArgs $smokeArgs -TimeoutMs $SmokeTimeoutMs -Summary $summary

Save-GitState 'postrun'
$after = @(Get-GameManifest)
$after | Set-Content -LiteralPath (Join-Path $reports 'postrun_game_sha256.tsv') -Encoding UTF8
Compare-Object -ReferenceObject $before -DifferenceObject $after |
    Sort-Object SideIndicator, InputObject |
    ForEach-Object {
        $side = if ($_.SideIndicator -eq '<=') { 'BEFORE_ONLY' } elseif ($_.SideIndicator -eq '=>') { 'AFTER_ONLY' } else { 'DIFF' }
        "$side`t$($_.InputObject)"
    } |
    Set-Content -LiteralPath (Join-Path $reports 'game_manifest_changes.tsv') -Encoding UTF8
