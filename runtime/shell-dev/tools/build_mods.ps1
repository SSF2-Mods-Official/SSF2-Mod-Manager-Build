# Compile each src/mods/<id> (built-in packs) and expansions/mods/<id> asconfig.json into mod.swf.
# Built-in packs write to data/ssf2mm/<id>/mod.swf through the "output" in their asconfig.json.
#
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\build_mods.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\build_mods.ps1 expansions
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\build_mods.ps1 -Release

[CmdletBinding()]
param(
	[Parameter(Position = 0, ValueFromRemainingArguments = $true)]
	[string[]]$Packs = @(),
	[string]$Sdk = "",
	[string]$Asconfigc = "",
	[switch]$Release
)

$ErrorActionPreference = "Stop"
. "$PSScriptRoot\_toolchain.ps1"
$gameRoot = Require-Ssf2GameRoot
$packRoots = @(
	(Join-Path $gameRoot "src\mods"),
	(Join-Path $gameRoot "expansions\mods")
)

function Get-PackDirs([string[]]$Only) {
	$packs = @()
	foreach ($root in $packRoots) {
		if (-not (Test-Path -LiteralPath $root)) { continue }
		Get-ChildItem -LiteralPath $root -Directory | Sort-Object Name | ForEach-Object {
			$name = $_.Name
			if ($name.StartsWith("_") -or $name.StartsWith(".")) { return }
			$asconfig = Join-Path $_.FullName "asconfig.json"
			if (-not (Test-Path -LiteralPath $asconfig)) { return }
			if ($Only.Count -gt 0 -and ($Only -notcontains $name)) { return }
			$packs += $_
		}
	}
	return $packs
}

function Build-Pack(
	[System.IO.DirectoryInfo]$Pack,
	[hashtable]$N2f,
	[bool]$Debug
) {
	$project = Join-Path $Pack.FullName "asconfig.json"
	$swf = Get-AsconfigOutput $project
	$asconfig = Resolve-AsconfigProject $project
	Write-Host "[build_mods] $($Pack.Name) ..."
	$argList = @($N2f.Script, "asconfig", "--project", $asconfig)
	if ($Debug) { $argList += "--debug" }
	Push-Location $Pack.FullName
	try {
		& $N2f.Python @argList
		$code = $LASTEXITCODE
	}
	finally {
		Pop-Location
	}
	if ($code -ne 0) {
		throw "[build_mods] FAILED $($Pack.Name) (exit $code)"
	}
	if (-not (Test-Path -LiteralPath $swf)) {
		throw "[build_mods] expected output missing: $swf"
	}
	foreach ($dir in @($Pack.FullName, (Split-Path -Parent $swf))) {
		Get-ChildItem -LiteralPath $dir -Filter "*-app.xml" -File -ErrorAction SilentlyContinue |
			Remove-Item -Force -ErrorAction SilentlyContinue
	}
	$size = (Get-Item -LiteralPath $swf).Length
	Write-Host "[build_mods] OK $($Pack.Name) -> $swf ($size bytes)"
}

$n2f = Get-N2fCommand
$only = @($Packs | Where-Object { $_ -and $_.Trim() -ne "" })
$packDirs = @(Get-PackDirs $only)
if ($packDirs.Count -eq 0) {
	throw "no packs to build (need src/mods/<id> or expansions/mods/<id> with asconfig.json)"
}

$debug = -not $Release.IsPresent
Write-Host "[build_mods] n2f=$($n2f.Script)"
foreach ($pack in $packDirs) {
	Build-Pack -Pack $pack -N2f $n2f -Debug $debug
}
Write-Host "[build_mods] done"
exit 0
