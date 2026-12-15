$ErrorActionPreference = "Stop"
$devRoot = Split-Path -Parent $PSScriptRoot
Set-Location $devRoot
. "$PSScriptRoot\_toolchain.ps1"
$gameRoot = Require-Ssf2GameRoot

$project = Write-Engine2Project $gameRoot
$projects = @($project)

$n2f = Get-N2fCommand

Write-Host "  n2f=$($n2f.Script)"
foreach ($project in $projects) {
	Write-Host "Compile: $project"
	& $n2f.Python $n2f.Script asconfig --project $project
	if ($LASTEXITCODE -ne 0) {
		exit $LASTEXITCODE
	}
}

$engineDir = Join-Path $gameRoot "data\engine"
Get-ChildItem -LiteralPath $engineDir -Filter "*-app.xml" -File -ErrorAction SilentlyContinue |
	Remove-Item -Force
Write-Host "Engine SWFs updated in data/engine. SSF2 Shell stays the one game folder."
exit 0
