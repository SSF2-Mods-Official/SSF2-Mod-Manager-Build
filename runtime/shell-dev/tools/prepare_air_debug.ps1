# Prepare AIR debug: overlay compiled SWF + debug sidecars onto the playable SSF2 Shell folder.
# ANEs, SSF2-app.xml, and icons live in shell-dev; they are copied to the game root only for F5.
$ErrorActionPreference = "Stop"
$devRoot = Split-Path -Parent $PSScriptRoot
. "$PSScriptRoot\_toolchain.ps1"
$gameRoot = Require-Ssf2GameRoot

$debugDir = Join-Path $devRoot ".debug"
$restoreDir = Join-Path $debugDir "restore"
$anesDir = Join-Path $debugDir "anes"
New-Item -ItemType Directory -Force -Path $restoreDir | Out-Null
New-Item -ItemType Directory -Force -Path $anesDir | Out-Null

$marker = Join-Path $restoreDir ".overlay-active"
$debugSwf = Join-Path $debugDir "SSF2.swf"
$devXml = Join-Path $devRoot "SSF2-app.xml"
$devIcons = Join-Path $devRoot "icons"
$gameSwf = Join-Path $gameRoot "SSF2.swf"
$gameXml = Join-Path $gameRoot "SSF2-app.xml"
$gameIcons = Join-Path $gameRoot "icons"

if (-not (Test-Path -LiteralPath $debugSwf)) {
	throw "Missing compiled SWF at $debugSwf - run ActionScript compile debug first."
}
if (-not (Test-Path -LiteralPath $devXml)) {
	throw "Missing debug descriptor at $devXml"
}

# Backup packaged game SWF once per overlay session (xml/anes/icons are debug-only)
if (-not (Test-Path -LiteralPath $marker)) {
	if (Test-Path -LiteralPath $gameSwf) {
		Copy-Item -LiteralPath $gameSwf -Destination (Join-Path $restoreDir "SSF2.swf") -Force
		Write-Host "Backed up packaged SSF2.swf"
	}
	New-Item -ItemType File -Force -Path $marker | Out-Null
}

Copy-Item -LiteralPath $debugSwf -Destination $gameSwf -Force
Copy-Item -LiteralPath $devXml -Destination $gameXml -Force
Write-Host "Overlaid debug SWF + SSF2-app.xml onto SSF2 Shell"

# Copy ANEs next to the game for ADL (extdir unpack still uses shell-dev copies)
Get-ChildItem -LiteralPath $devRoot -Filter "*.ane" -ErrorAction SilentlyContinue | ForEach-Object {
	Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $gameRoot $_.Name) -Force
	Write-Host "Overlaid $($_.Name)"
}

if (Test-Path -LiteralPath $devIcons) {
	if (Test-Path -LiteralPath $gameIcons) { Remove-Item -LiteralPath $gameIcons -Recurse -Force }
	Copy-Item -LiteralPath $devIcons -Destination $gameIcons -Recurse -Force
	Write-Host "Overlaid icons\"
}

# Unpack ANEs for ADL -extdir from shell-dev
$aneSources = @(Get-ChildItem -LiteralPath $devRoot -Filter "*.ane" -ErrorAction SilentlyContinue)
$seen = @{}
Add-Type -AssemblyName System.IO.Compression.FileSystem
foreach ($ane in $aneSources) {
	if ($seen.ContainsKey($ane.Name)) { continue }
	$seen[$ane.Name] = $true
	$dest = Join-Path $anesDir $ane.Name
	$unpackMarker = Join-Path $dest ".ssf2mm-unpacked"
	$aneTime = $ane.LastWriteTimeUtc
	if ((Test-Path -LiteralPath $unpackMarker) -and ((Get-Item -LiteralPath $unpackMarker).LastWriteTimeUtc -ge $aneTime)) {
		continue
	}
	if (Test-Path -LiteralPath $dest) {
		Remove-Item -LiteralPath $dest -Recurse -Force
	}
	$tmpZip = Join-Path $env:TEMP ("ssf2mm-" + $ane.Name + ".zip")
	Copy-Item -LiteralPath $ane.FullName -Destination $tmpZip -Force
	New-Item -ItemType Directory -Force -Path $dest | Out-Null
	[System.IO.Compression.ZipFile]::ExtractToDirectory($tmpZip, $dest)
	Remove-Item -LiteralPath $tmpZip -Force
	New-Item -ItemType File -Force -Path $unpackMarker | Out-Null
	Write-Host "Unpacked $($ane.Name) for AIR debug"
}

function Remove-ExtDirLink([string]$path) {
	if (-not (Test-Path -LiteralPath $path)) {
		return
	}
	$item = Get-Item -LiteralPath $path -Force
	if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
		cmd /c "rmdir `"$path`"" | Out-Null
		return
	}
	Remove-Item -LiteralPath $path -Recurse -Force
}

# Point shell-dev/.as3mxml-unpackaged-anes at .debug/anes (launch.json extdir)
$extdirLink = Join-Path $devRoot ".as3mxml-unpackaged-anes"
Remove-ExtDirLink $extdirLink
cmd /c "mklink /J `"$extdirLink`" `"$anesDir`"" | Out-Null

# ADL cannot be passed a -extdir path that contains spaces (SSF2 Mod Manager).
$gitRoot = $devRoot
while ($gitRoot -and -not (Test-Path -LiteralPath (Join-Path $gitRoot ".git"))) {
	$parent = Split-Path $gitRoot
	if ($parent -eq $gitRoot) { $gitRoot = $null; break }
	$gitRoot = $parent
}
if ($gitRoot) {
	$link = Join-Path $gitRoot ".as3mxml-unpackaged-anes"
	Remove-ExtDirLink $link
	cmd /c "mklink /J `"$link`" `"$anesDir`"" | Out-Null
}

Write-Host "AIR debug overlay ready."
