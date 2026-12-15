$ErrorActionPreference = "Stop"
$devRoot = Split-Path -Parent $PSScriptRoot
Set-Location $devRoot
. "$PSScriptRoot\_toolchain.ps1"
$gameRoot = Require-Ssf2GameRoot

$out = Join-Path $devRoot ".ssf2-air-out"
if (Test-Path $out) {
	Remove-Item -LiteralPath $out -Recurse -Force
	Write-Host "Removed leftover package output $out"
}

Write-Host "SSF2 Shell is the only game folder. This script does not package a second build or copy a runtime over it."
Write-Host "  game=$gameRoot"
Write-Host "Bootstrap in SSF2.swf loads data/engine/engine1.swf, then engine2.swf."
exit 0
