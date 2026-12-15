$ErrorActionPreference = "Stop"
$devRoot = Split-Path -Parent $PSScriptRoot
Set-Location $devRoot

# Starter SWF only. Never touch SSF2 Shell game data.
$targets = @(
	(Join-Path $devRoot ".debug\SSF2.swf"),
	(Join-Path $devRoot ".ssf2-air-out"),
	(Join-Path $devRoot "SSF2.swf")
)
foreach ($path in $targets) {
	if (Test-Path $path) {
		Remove-Item -LiteralPath $path -Recurse -Force
		Write-Host "Removed $path"
	}
}
Write-Host "Starter clean complete. SSF2 Shell game data was not modified."
