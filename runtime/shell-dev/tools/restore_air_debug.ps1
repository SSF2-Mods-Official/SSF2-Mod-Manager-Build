# After F5: restore packaged SSF2.swf and remove debug-only overlays (xml, anes, icons).
$ErrorActionPreference = "Stop"
$devRoot = Split-Path -Parent $PSScriptRoot
. "$PSScriptRoot\_toolchain.ps1"
$gameRoot = Require-Ssf2GameRoot

$restoreDir = Join-Path $devRoot ".debug\restore"
$marker = Join-Path $restoreDir ".overlay-active"
if (-not (Test-Path -LiteralPath $marker)) {
	Write-Host "No active AIR debug overlay to restore."
	exit 0
}

$bak = Join-Path $restoreDir "SSF2.swf"
$dest = Join-Path $gameRoot "SSF2.swf"
if (Test-Path -LiteralPath $bak) {
	Copy-Item -LiteralPath $bak -Destination $dest -Force
	Write-Host "Restored SSF2.swf"
}

# ANEs are copied onto the game root only for ADL. SSF2-app.xml and icons stay;
# they belong next to SSF2.swf in this folder.
Get-ChildItem -LiteralPath $gameRoot -Filter "*.ane" -ErrorAction SilentlyContinue | ForEach-Object {
	Remove-Item -LiteralPath $_.FullName -Force
	Write-Host "Removed overlaid $($_.Name)"
}

Remove-Item -LiteralPath $marker -Force -ErrorAction SilentlyContinue
Write-Host "AIR debug overlay restored."
exit 0
