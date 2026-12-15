# Shared resolve helpers for shell-dev tools.
# Dot-source from other scripts: . "$PSScriptRoot\_toolchain.ps1"
#
# Layout:
#   SSF2 Mod Manager/
#     runtime/
#       shell-dev/          <- this folder (Ssf2DevRoot)
#         tools/
#     SSF2 Shell/           <- game (Ssf2GameRoot), has Super Smash Flash 2 Beta.exe
#       data/engine
#       data/ssf2mm

$script:Ssf2DevRoot = Split-Path -Parent $PSScriptRoot
$script:Ssf2GameRoot = $script:Ssf2DevRoot
while ($script:Ssf2GameRoot) {
	$exe = Join-Path $script:Ssf2GameRoot "Super Smash Flash 2 Beta.exe"
	if (Test-Path -LiteralPath $exe) { break }
	$parent = Split-Path -Parent $script:Ssf2GameRoot
	if (-not $parent -or $parent -eq $script:Ssf2GameRoot) {
		$script:Ssf2GameRoot = $null
		break
	}
	$script:Ssf2GameRoot = $parent
}
if (-not $script:Ssf2GameRoot) {
	$manager = Split-Path -Parent (Split-Path -Parent $script:Ssf2DevRoot)
	$sibling = Join-Path $manager "SSF2 Shell"
	$exe = Join-Path $sibling "Super Smash Flash 2 Beta.exe"
	if (Test-Path -LiteralPath $exe) {
		$script:Ssf2GameRoot = $sibling
	}
}
if (-not $script:Ssf2GameRoot) {
	$settings = Join-Path $env:APPDATA "SSF2ModManager\user-settings.json"
	if (Test-Path -LiteralPath $settings) {
		try {
			$saved = (Get-Content -LiteralPath $settings -Raw | ConvertFrom-Json).LauncherInstallFolder
			foreach ($candidate in @($saved, (Join-Path ([string]$saved) "SSF2 Shell"))) {
				if ($candidate -and (Test-Path -LiteralPath (Join-Path $candidate "Super Smash Flash 2 Beta.exe"))) {
					$script:Ssf2GameRoot = $candidate
					break
				}
			}
		} catch { }
	}
}
if ($script:Ssf2GameRoot) {
	$script:Ssf2ModManagerRoot = Split-Path -Parent $script:Ssf2GameRoot
} else {
	$script:Ssf2ModManagerRoot = $null
}
# Back-compat alias
$script:Ssf2ShellRoot = $script:Ssf2DevRoot

function Get-Next2FlashRoot {
	if ($env:NEXT2FLASH_HOME -and (Test-N2fRoot $env:NEXT2FLASH_HOME)) {
		return (Resolve-Path $env:NEXT2FLASH_HOME).Path
	}
	$dir = $script:Ssf2ModManagerRoot
	if (-not $dir) { $dir = $script:Ssf2DevRoot }
	for ($i = 0; $i -lt 8 -and $dir; $i++) {
		$parent = Split-Path -Parent $dir
		if (-not $parent) { break }
		$sibling = Join-Path $parent "Next2Flash"
		if (Test-N2fRoot $sibling) {
			return (Resolve-Path $sibling).Path
		}
		if ($parent -eq $dir) { break }
		$dir = $parent
	}
	$docs = Join-Path $env:USERPROFILE "Documents\GitHub\Next2Flash"
	if (Test-Path (Join-Path $docs "toolchain\ffdec\ffdec.jar")) {
		return (Resolve-Path $docs).Path
	}
	$downloaded = Join-Path $env:LOCALAPPDATA "SSF2ModManager\Next2Flash"
	if (Test-N2fRoot $downloaded) { return (Resolve-Path $downloaded).Path }
	if (Test-Path -LiteralPath $downloaded) {
		foreach ($child in (Get-ChildItem -LiteralPath $downloaded -Directory)) {
			if (Test-N2fRoot $child.FullName) { return $child.FullName }
		}
	}
	return $null
}

function Test-N2fRoot([string]$path) {
	if (-not $path) { return $false }
	$dev = (Test-Path (Join-Path $path "app\n2f.py")) -and (Test-Path (Join-Path $path "toolchain\ffdec\ffdec.jar"))
	$release = (Test-Path (Join-Path $path "runtime\resources\app\n2f.py")) -and (Test-Path (Join-Path $path "runtime\resources\toolchain\ffdec\ffdec.jar"))
	return $dev -or $release
}

function Get-N2fCommand {
	$root = Get-Next2FlashRoot
	if (-not $root) {
		throw "Next2Flash is not installed. Open SSF2 Mod Manager so it can download Next2Flash."
	}
	$releasePy = Join-Path $root "runtime\resources\python\python.exe"
	$releaseScript = Join-Path $root "runtime\resources\app\n2f.py"
	if ((Test-Path -LiteralPath $releasePy) -and (Test-Path -LiteralPath $releaseScript)) {
		return @{ Python = $releasePy; Script = $releaseScript }
	}
	$python = (Get-Command python -ErrorAction SilentlyContinue).Source
	if (-not $python) { throw "python.exe was not found for the Next2Flash checkout at $root" }
	return @{ Python = $python; Script = (Join-Path $root "app\n2f.py") }
}

function Get-Ssf2BundledJava {
	$n2f = Get-Next2FlashRoot
	$candidates = @(
		$env:SSF2_JAVA,
		$(if ($n2f) { Join-Path $n2f "toolchain\jre\bin\java.exe" }),
		$(if ($n2f) { Join-Path $n2f "runtime\resources\toolchain\jre\bin\java.exe" }),
		$(if ($n2f) { Join-Path $n2f "toolchain\flex_sdk\jre\bin\java.exe" }),
		(Join-Path $script:Ssf2ModManagerRoot "runtime\jre\bin\java.exe"),
		(Join-Path $script:Ssf2GameRoot "..\runtime\jre\bin\java.exe"),
		(Join-Path $script:Ssf2ModManagerRoot "jre\bin\java.exe")
	)
	foreach ($c in $candidates) {
		if ($c -and (Test-Path -LiteralPath $c)) {
			return (Resolve-Path -LiteralPath $c).Path
		}
	}
	if ($env:JAVA_HOME) {
		$jh = Join-Path $env:JAVA_HOME "bin\java.exe"
		if (Test-Path -LiteralPath $jh) { return (Resolve-Path -LiteralPath $jh).Path }
	}
	$adoptium = "C:\Program Files\Eclipse Adoptium\jdk-17.0.19.10-hotspot\bin\java.exe"
	if (Test-Path -LiteralPath $adoptium) { return $adoptium }
	$onPath = Get-Command java -ErrorAction SilentlyContinue
	if ($onPath) { return $onPath.Source }
	return $null
}

function Get-Ssf2AirSdk {
	param([string]$Override = "")
	$n2f = Get-Next2FlashRoot
	$candidates = @(
		$Override,
		$env:SSF2_AIR_SDK,
		$(if ($n2f) { Join-Path $n2f "toolchain\aflex_lite" }),
		$(if ($n2f) { Join-Path $n2f "runtime\resources\toolchain\aflex_lite" }),
		"C:\aflex_sdk",
		"c:\aflex_sdk",
		(Join-Path $script:Ssf2ModManagerRoot "runtime\aflex_lite"),
		(Join-Path $script:Ssf2GameRoot "..\runtime\aflex_lite"),
		(Join-Path $script:Ssf2ModManagerRoot "aflex_lite")
	)
	foreach ($c in $candidates) {
		if (-not $c) { continue }
		if (-not (Test-Path -LiteralPath $c)) { continue }
		$desc = Join-Path $c "templates\air\descriptor-template.xml"
		# Prefer full AIR SDKs; accept aflex_lite only when no descriptor-capable SDK exists.
		if (Test-Path -LiteralPath $desc) {
			return (Resolve-Path -LiteralPath $c).Path
		}
	}
	foreach ($c in $candidates) {
		if (-not $c) { continue }
		if (Test-Path -LiteralPath $c) {
			return (Resolve-Path -LiteralPath $c).Path
		}
	}
	return $null
}

function Get-Ssf2AsconfigcJar {
	param([string]$Override = "")
	if ($Override -and (Test-Path -LiteralPath $Override)) {
		return (Resolve-Path -LiteralPath $Override).Path
	}
	if ($env:ASCONFIGC_JAR -and (Test-Path -LiteralPath $env:ASCONFIGC_JAR)) {
		return (Resolve-Path -LiteralPath $env:ASCONFIGC_JAR).Path
	}
	# Prefer the AS3MXML extension jar (ships commons-cli next to it).
	$roots = @(
		(Join-Path $env:USERPROFILE ".cursor\extensions"),
		(Join-Path $env:USERPROFILE ".vscode\extensions")
	)
	foreach ($base in $roots) {
		if (Test-Path $base) {
			$jar = Get-ChildItem -Path $base -Filter "asconfigc.jar" -Recurse -ErrorAction SilentlyContinue |
				Where-Object { Test-Path (Join-Path $_.DirectoryName "commons-cli-1.4.jar") } |
				Sort-Object LastWriteTime -Descending |
				Select-Object -First 1
			if ($jar) { return $jar.FullName }
		}
	}
	$vendored = Join-Path $PSScriptRoot "asconfigc\asconfigc.jar"
	if (Test-Path -LiteralPath $vendored) {
		return (Resolve-Path -LiteralPath $vendored).Path
	}
	$onPath = Get-Command asconfigc -ErrorAction SilentlyContinue
	if ($onPath) { return $onPath.Source }
	return $null
}

function Require-Ssf2Java {
	$java = Get-Ssf2BundledJava
	if (-not $java) {
		throw "java not found. Expected Next2Flash toolchain\jre\bin\java.exe, or set SSF2_JAVA."
	}
	return $java
}

function Require-Ssf2AirSdk {
	param([string]$Override = "")
	$sdk = Get-Ssf2AirSdk -Override $Override
	if (-not $sdk) {
		throw "AIR/Flex SDK not found. Expected Next2Flash toolchain\aflex_lite, or set SSF2_AIR_SDK / install C:\aflex_sdk."
	}
	return $sdk
}

function Require-Ssf2AsconfigcJar {
	param([string]$Override = "")
	$jar = Get-Ssf2AsconfigcJar -Override $Override
	if (-not $jar) {
		throw "asconfigc.jar not found. Run Mod Manager Setup Modding Tools, or place tools\asconfigc\asconfigc.jar."
	}
	return $jar
}

function Get-DecompiledExterns([string]$GameRoot) {
	$externs = Join-Path $GameRoot "expansions\decompiled\engine2\externs"
	if (-not (Test-Path -LiteralPath (Join-Path $externs "link-report.xml"))) {
		throw "Decompile the SWF first. Linked libraries are written once next to the scripts."
	}
	return $externs
}

function Ensure-Engine2LinkReport([string]$GameRoot) {
	$engine2 = Join-Path $GameRoot "expansions\decompiled\engine2"
	$report = Join-Path $engine2 "externs\engine2-link-report.xml"
	if (Test-Path -LiteralPath $report) { return $report }
	$defs = New-Object System.Collections.Generic.List[string]
	foreach ($name in @("scripts", "unchanged", "changed")) {
		$root = Join-Path $engine2 $name
		if (-not (Test-Path -LiteralPath $root)) { continue }
		Get-ChildItem -LiteralPath $root -Recurse -Filter "*.as" | ForEach-Object {
			$rel = [System.IO.Path]::ChangeExtension($_.FullName.Substring($root.Length).TrimStart('\'), $null).TrimEnd('.')
			$parts = $rel.Split('\')
			$cls = $parts[-1]
			$pkg = ($parts[0..($parts.Length - 2)] -join ".")
			if ($parts.Length -eq 1) { $defs.Add($cls) } else { $defs.Add($pkg + ":" + $cls) }
		}
	}
	$sb = New-Object System.Text.StringBuilder
	[void]$sb.AppendLine("<report><scripts>")
	foreach ($def in ($defs | Sort-Object -Unique)) {
		[void]$sb.AppendLine('<script name="' + $def + '"><def id="' + $def + '" /></script>')
	}
	[void]$sb.AppendLine("</scripts></report>")
	New-Item -ItemType Directory -Force -Path (Split-Path -Parent $report) | Out-Null
	[System.IO.File]::WriteAllText($report, $sb.ToString())
	return $report
}

function Get-AsconfigOutput([string]$Project) {
	$dir = Split-Path -Parent $Project
	$text = [System.IO.File]::ReadAllText($Project)
	$match = [regex]::Match($text, '"output"\s*:\s*"([^"]*)"')
	$rel = "mod.swf"
	if ($match.Success -and $match.Groups[1].Value) { $rel = $match.Groups[1].Value }
	if ([System.IO.Path]::IsPathRooted($rel)) { return [System.IO.Path]::GetFullPath($rel) }
	return [System.IO.Path]::GetFullPath((Join-Path $dir $rel))
}

function Resolve-AsconfigProject([string]$Project) {
	$text = [System.IO.File]::ReadAllText($Project)
	if ($text -notmatch "engine[/\\]resources") { return $Project }
	$game = Require-Ssf2GameRoot
	$externs = (Get-DecompiledExterns $game).Replace("\", "/")
	[void](Ensure-Engine2LinkReport $game)
	$map = @{
		"engine1-code.swc" = "engine1.swc"
		"engine1-link-report.xml" = "link-report.xml"
		"engine2-link-report.xml" = "engine2-link-report.xml"
		"SSF2.swc" = "SSF2.swc"
	}
	foreach ($name in $map.Keys) {
		$abs = $externs + "/" + $map[$name]
		$text = [regex]::Replace($text, "(?:(?:\.\./)|(?:\.\.\\))*engine[/\\]resources[/\\]" + [regex]::Escape($name), $abs.Replace("\", "/"))
	}
	$dir = Split-Path -Parent $Project
	$text = Set-AsconfigPaths $text $dir "source-path" $true
	$unchanged = Join-Path $game "data\engine\decompiled\unchanged"
	if (-not (Test-Path -LiteralPath $unchanged)) {
		foreach ($name in @("scripts", "unchanged", "changed")) {
			$engineSrc = (Join-Path $game ("expansions\decompiled\engine2\" + $name)).Replace("\", "/")
			if ((Test-Path -LiteralPath $engineSrc) -and ($text -notmatch [regex]::Escape($engineSrc))) {
				$text = $text -replace '"source-path": \[', ('"source-path": ["' + $engineSrc + '", ')
			}
		}
	}
	$text = Set-AsconfigPaths $text $dir "external-library-path" $true
	$text = Set-AsconfigPaths $text $dir "load-externs" $true
	foreach ($ane in [regex]::Matches($text, '"([^"/\\]+\.ane)"')) {
		$name = $ane.Groups[1].Value
		$devAne = Join-Path $script:Ssf2DevRoot $name
		if (-not (Test-Path -LiteralPath (Join-Path $dir $name)) -and (Test-Path -LiteralPath $devAne)) {
			$text = $text.Replace('"' + $name + '"', '"' + $devAne.Replace("\", "/") + '"')
		}
	}
	$out = Get-AsconfigOutput $Project
	$text = [regex]::Replace($text, '"output"\s*:\s*"[^"]*"', ('"output": "' + $out.Replace("\", "/") + '"'), 1)
	$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("ssf2mm-" + [guid]::NewGuid().ToString("N") + ".json")
	[System.IO.File]::WriteAllText($tmp, $text)
	return $tmp
}

function Set-AsconfigPaths([string]$Text, [string]$Dir, [string]$Key, [bool]$DropMissing) {
	$pattern = '"' + $Key + '"\s*:\s*\[([^\]]*)\]'
	$match = [regex]::Match($Text, $pattern)
	if (-not $match.Success) { return $Text }
	$kept = @()
	foreach ($found in [regex]::Matches($match.Groups[1].Value, '"([^"]+)"')) {
		$entry = $found.Groups[1].Value
		$full = $entry
		if (-not [System.IO.Path]::IsPathRooted($entry)) {
			$full = [System.IO.Path]::GetFullPath((Join-Path $Dir $entry))
		}
		if ($DropMissing -and -not (Test-Path -LiteralPath $full)) { continue }
		$kept += $full.Replace("\", "/")
	}
	$json = ($kept | ForEach-Object { '"' + $_ + '"' }) -join ", "
	return [regex]::Replace($Text, $pattern, ('"' + $Key + '": [' + $json + ']'), 1)
}

function Write-Engine2Project([string]$GameRoot) {
	$engine2 = Join-Path $GameRoot "expansions\decompiled\engine2"
	$externs = Get-DecompiledExterns $GameRoot
	$sources = @()
	foreach ($name in @("unchanged", "changed")) {
		$sub = Join-Path $engine2 $name
		if (Test-Path -LiteralPath $sub) { $sources += $sub }
	}
	if ($sources.Count -eq 0) {
		$scripts = Join-Path $engine2 "scripts"
		if (Test-Path -LiteralPath (Join-Path $scripts "com")) { $sources += $scripts }
		else { $sources += $engine2 }
	}
	function Quote-JsonPath([string]$Path) {
		return '"' + ($Path.Replace("\", "/")) + '"'
	}
	$classes = @()
	foreach ($root in $sources) {
		Get-ChildItem -LiteralPath $root -Recurse -Filter "*.as" | ForEach-Object {
			if ($_.Name.Contains('$') -or $_.Name.Contains(' ')) { return }
			$rel = $_.FullName.Substring($root.Length).TrimStart('\')
			$classes += [System.IO.Path]::ChangeExtension($rel, $null).TrimEnd('.').Replace('\', '.')
		}
	}
	$classes = @($classes | Sort-Object -Unique)
	$main = @($classes | Where-Object { $_ -eq "Main" -or $_.EndsWith(".Main") } | Select-Object -First 1)
	if (-not $main) { $main = $classes | Select-Object -First 1 }
	$srcJson = ($sources | ForEach-Object { Quote-JsonPath $_ }) -join ", "
	$classJson = ($classes | ForEach-Object { Quote-JsonPath $_ }) -join ", "
	$swcs = @(Get-ChildItem -LiteralPath $externs -Filter "*.swc" | Sort-Object Name | ForEach-Object { $_.FullName })
	$n2f = Get-Next2FlashRoot
	if ($n2f) {
		foreach ($libs in @(
			(Join-Path $n2f "toolchain\aflex_lite\frameworks\libs"),
			(Join-Path $n2f "runtime\resources\toolchain\aflex_lite\frameworks\libs")
		)) {
			$air = Join-Path $libs "air\airglobal.swc"
			if (Test-Path -LiteralPath $air) { $swcs += $air; break }
		}
	}
	$swcJson = ($swcs | ForEach-Object { Quote-JsonPath $_ }) -join ", "
	$output = Join-Path $GameRoot "data\engine\engine2.swf"
	$json = @"
{
  "mainClass": "$main",
  "compilerOptions": {
    "source-path": [$srcJson],
    "includes": [$classJson],
    "external-library-path": [$swcJson],
    "target-player": "32.0",
    "optimize": true,
    "strict": false,
    "warnings": false,
    "static-link-runtime-shared-libraries": true,
    "load-externs": [$(Quote-JsonPath (Join-Path $externs "link-report.xml"))],
    "link-report": $(Quote-JsonPath (Join-Path $externs "engine2-link-report.xml")),
    "output": $(Quote-JsonPath $output)
  }
}
"@
	$tmp = Join-Path ([System.IO.Path]::GetTempPath()) "ssf2mm-asconfig-engine2.json"
	[System.IO.File]::WriteAllText($tmp, $json)
	return $tmp
}

function Require-Ssf2GameRoot {
	if (-not $script:Ssf2GameRoot -or -not (Test-Path -LiteralPath $script:Ssf2GameRoot)) {
		throw "SSF2 Shell game folder not found above $($script:Ssf2DevRoot) (expected Super Smash Flash 2 Beta.exe)."
	}
	return $script:Ssf2GameRoot
}
