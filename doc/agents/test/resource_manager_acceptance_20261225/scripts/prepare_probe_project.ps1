[CmdletBinding()]
param(
	[string]$Source = 'D:\home\github\marsh-heros\game',
	[Parameter(Mandatory = $true)]
	[string]$Destination
)

# Creates a disposable copy of the project and enables only the test observer in that copy.
# The delivered game directory and its project.godot are never opened for writing.
$ErrorActionPreference = 'Stop'
$probeSource = Join-Path $PSScriptRoot 'rm_editor_probe'
$probeResPath = 'res://addons/rm_acceptance_probe/plugin.cfg'

if (-not (Test-Path -LiteralPath (Join-Path $Source 'project.godot') -PathType Leaf)) {
	throw "Source project not found: $Source"
}
if (Test-Path -LiteralPath $Destination) {
	throw "Destination already exists; refusing to overwrite: $Destination"
}

New-Item -ItemType Directory -Path $Destination -Force | Out-Null
& robocopy $Source $Destination /E /XD "$Source\.godot" /COPY:DAT /R:1 /W:1 /NFL /NDL /NP /NJH /NJS
if ($LASTEXITCODE -gt 7) {
	throw "robocopy failed with exit code $LASTEXITCODE"
}

$probeDestination = Join-Path $Destination 'addons\rm_acceptance_probe'
Copy-Item -LiteralPath $probeSource -Destination $probeDestination -Recurse

$cfgPath = Join-Path $Destination 'project.godot'
$text = [System.IO.File]::ReadAllText($cfgPath, [System.Text.Encoding]::UTF8)
$matches = [regex]::Matches($text, '(?m)^enabled=PackedStringArray\(([^\r\n]*)\)$')
if ($matches.Count -ne 1) {
	throw "Expected exactly one single-line editor_plugins enabled entry, got $($matches.Count)"
}
$match = $matches[0]
$inner = $match.Groups[1].Value
if ($inner.Contains($probeResPath)) {
	throw 'Probe plugin unexpectedly already enabled'
}
if ($inner.Trim().Length -gt 0) {
	$inner = "$inner, `"$probeResPath`""
} else {
	$inner = "`"$probeResPath`""
}
$enabledLine = "enabled=PackedStringArray($inner)"
$newText = $text.Remove($match.Index, $match.Length).Insert($match.Index, $enabledLine)
# Edit only the enabled line text; preserve the source file's line endings and trailing newline.
[System.IO.File]::WriteAllText($cfgPath, $newText, [System.Text.UTF8Encoding]::new($false))

Write-Output "[prepare_probe_project] source=$Source destination=$Destination"
Write-Output "[prepare_probe_project] $enabledLine"
Write-Output "[prepare_probe_project] probe copied to $probeDestination"
exit 0
