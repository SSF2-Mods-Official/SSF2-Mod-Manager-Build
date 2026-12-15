$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
. "$PSScriptRoot\_toolchain.ps1"

$project = Join-Path $root "asconfig.json"
if (-not (Test-Path $project)) {
	throw "asconfig.json not found in $root"
}

$n2f = Get-N2fCommand

Write-Host "Compiling release SWF via n2f asconfig..."
& $n2f.Python $n2f.Script asconfig --project $project
$code = $LASTEXITCODE
if ($code -ne 0) {
	Write-Host "asconfigc failed with exit $code"
	exit $code
}

$built = Join-Path $root ".debug\SSF2.swf"
$gameSwf = Join-Path (Require-Ssf2GameRoot) "SSF2.swf"
Copy-Item -LiteralPath $built -Destination $gameSwf -Force
Write-Host "Compile release complete. Copied to $gameSwf"
exit 0
