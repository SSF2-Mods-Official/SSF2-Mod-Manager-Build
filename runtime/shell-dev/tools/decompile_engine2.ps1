# Decompile engine2.swf, then sort sources into unchanged/ and changed/.
$ErrorActionPreference = "Stop"
$devRoot = Split-Path -Parent $PSScriptRoot
. "$PSScriptRoot\_toolchain.ps1"
$gameRoot = Require-Ssf2GameRoot
Set-Location $gameRoot

$n2f = Get-N2fCommand
$swf = Join-Path $gameRoot "data\engine\engine2.swf"

$decompiled = Join-Path $gameRoot "expansions\decompiled\engine2"
$changed = Join-Path $decompiled "changed"
$unchanged = Join-Path $decompiled "unchanged"
$assets = Join-Path $decompiled "_assets"
$idkRoot = $env:SSF2_IDK_ROOT
$backup = Join-Path ([System.IO.Path]::GetTempPath()) ("ssf2-changed-" + [guid]::NewGuid().ToString("N"))

if (Test-Path -LiteralPath $changed) {
	Copy-Item -LiteralPath $changed -Destination $backup -Recurse
}

function Normalize-As([string]$text) {
	$t = $text -replace "`r`n", "`n" -replace "`r", "`n"
	$t = [regex]::Replace($t, '\[Embed\s*\(\s*source\s*=\s*[''"][^''"]+[''"]', '[Embed(source = "EMBED"')
	return $t.Trim()
}

function Rewrite-Embed([string]$text, [string]$fileName) {
	$bins = @{
		"ProfanityFilter_wordfilter.as" = "1_com.mcleodgaming.ssf2.util.ProfanityFilter_wordfilter.bin"
		"ResourceManager_manifestJSON.as" = "2_com.mcleodgaming.ssf2.util.ResourceManager_manifestJSON.bin"
		"CountryRegionData_countryRegionDataJSON.as" = "3_com.mcleodgaming.ssf2.util.CountryRegionData_countryRegionDataJSON.bin"
	}
	if (-not $bins.ContainsKey($fileName)) { return $text }
	$bin = $bins[$fileName]
	$replacement = '[Embed(source = "../../../../../_assets/' + $bin + '"'
	return [regex]::Replace($text, '\[Embed\s*\(\s*source\s*=\s*[''"][^''"]+[''"]', $replacement)
}

function Copy-TreeFile([string]$src, [string]$dest) {
	New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dest) | Out-Null
	Copy-Item -LiteralPath $src -Destination $dest -Force
}

Write-Host "Decompile via n2f…"
& $n2f.Python $n2f.Script decompile $swf --all -d $decompiled @args
$code = $LASTEXITCODE
if ($code -ne 0) {
	if (Test-Path -LiteralPath $backup) {
		New-Item -ItemType Directory -Force -Path $changed | Out-Null
		Copy-Item -Path (Join-Path $backup "*") -Destination $changed -Recurse -Force
		Write-Host "Decompile failed. Restored changed\."
	}
	Remove-Item -LiteralPath $backup -Recurse -Force -ErrorAction SilentlyContinue
	exit $code
}

$scripts = Join-Path $decompiled "scripts"
if (-not (Test-Path -LiteralPath (Join-Path $scripts "com"))) {
	$com = Get-ChildItem -LiteralPath $decompiled -Recurse -Directory -Filter "com" |
		Where-Object { Test-Path (Join-Path $_.FullName "mcleodgaming\ssf2") } |
		Select-Object -First 1
	if ($com) { $scripts = Split-Path -Parent $com.FullName }
}
if (-not (Test-Path -LiteralPath $scripts)) {
	throw "JPEXS export did not produce a scripts folder under $decompiled"
}

$utf8 = New-Object System.Text.UTF8Encoding $false
$placed = New-Object System.Collections.Generic.HashSet[string]
$sameCount = 0
$changedCount = 0
Get-ChildItem -LiteralPath $scripts -Recurse -Filter "*.as" | ForEach-Object {
	$rel = $_.FullName.Substring($scripts.Length).TrimStart('\')
	if ($rel -like "_assets\*") { return }
	$exportText = [System.IO.File]::ReadAllText($_.FullName)
	$idkFile = if ($idkRoot) { Join-Path $idkRoot $rel } else { "" }
	$same = $false
	if ($idkFile -and (Test-Path -LiteralPath $idkFile)) {
		$idkText = [System.IO.File]::ReadAllText($idkFile)
		$same = (Normalize-As $exportText) -eq (Normalize-As $idkText)
	}
	if ($same) {
		$outText = Rewrite-Embed $exportText $_.Name
		$dest = Join-Path $unchanged $rel
		New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dest) | Out-Null
		[System.IO.File]::WriteAllText($dest, $outText, $utf8)
		$script:sameCount++
	}
	else {
		$fromBackup = Join-Path $backup $rel
		$dest = Join-Path $changed $rel
		if (Test-Path -LiteralPath $fromBackup) {
			Copy-TreeFile $fromBackup $dest
		}
		else {
			New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dest) | Out-Null
			[System.IO.File]::WriteAllText($dest, (Rewrite-Embed $exportText $_.Name), $utf8)
		}
		$script:changedCount++
	}
	[void]$placed.Add($rel)
}

if (Test-Path -LiteralPath $backup) {
	Get-ChildItem -LiteralPath $backup -Recurse -Filter "*.as" | ForEach-Object {
		$rel = $_.FullName.Substring($backup.Length).TrimStart('\')
		if ($placed.Contains($rel)) { return }
		Copy-TreeFile $_.FullName (Join-Path $changed $rel)
		Write-Host "Kept curated $rel"
	}
}

$exportAssets = Join-Path $scripts "_assets"
New-Item -ItemType Directory -Force -Path $assets | Out-Null
if (Test-Path -LiteralPath $exportAssets) {
	Get-ChildItem -LiteralPath $exportAssets -File | ForEach-Object {
		Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $assets $_.Name) -Force
	}
}
if (Test-Path -LiteralPath $scripts) {
	Remove-Item -LiteralPath $scripts -Recurse -Force
}
Remove-Item -LiteralPath $backup -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "Sorted export: unchanged $sameCount, changed $changedCount."
exit 0
