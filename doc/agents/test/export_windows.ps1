# Run from PowerShell using the bundled engine and matching Windows export templates.
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../../..')).Path
$godot = Join-Path $root '.godot_v4.8/Godot_v4.8-stable_win64_console.exe'
$project = Join-Path $root 'game'
$output = Join-Path $root 'dist/MarshHeros-v0.17'
$limbo = Join-Path $project 'addons/limboai'
$library = Get-Item -LiteralPath (Join-Path $limbo 'bin/liblimboai.windows.template_release.x86_64.dll')
New-Item -ItemType Directory -Force -Path $output | Out-Null
& $godot --headless --path $project --import
if ($LASTEXITCODE) { throw 'Asset import failed' }
& $godot --headless --path $project --export-release 'Windows Desktop' (Join-Path $output 'MarshHeros.exe')
if ($LASTEXITCODE) { throw 'Export failed' }
# GDExtension libraries must be shipped alongside the embedded game pack.
$exported = Join-Path $output $library.Name
if ((Get-FileHash -LiteralPath $exported).Hash -ne (Get-FileHash -LiteralPath $library.FullName).Hash) {
    throw 'LimboAI release library mismatch'
}
& $godot --headless --path $project --script (Join-Path $PSScriptRoot 'licenses.gd') -- $output
if ($LASTEXITCODE) { throw 'Failed to write licenses' }
Copy-Item -LiteralPath (Join-Path $project 'art/OFL.txt') -Destination $output
Copy-Item -LiteralPath (Join-Path $limbo 'LICENSE.md') -Destination (Join-Path $output 'LimboAI-LICENSE.md')
Copy-Item -LiteralPath (Join-Path $limbo 'LOGO_LICENSE.md') -Destination (Join-Path $output 'LimboAI-LOGO_LICENSE.md')
Copy-Item -LiteralPath (Join-Path $project 'addons/GodotGAS/LICENSE') -Destination (Join-Path $output 'GodotGAS-LICENSE.txt')
Copy-Item -LiteralPath (Join-Path $project 'addons/dialogue_manager/LICENSE') -Destination (Join-Path $output 'DialogueManager-LICENSE.txt')
