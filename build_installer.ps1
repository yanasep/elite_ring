<#
Builds the Flutter Windows release bundle and packages it with Inno Setup.

Usage:
  .\build_installer.ps1
  .\build_installer.ps1 -InnoSetupCompiler "C:\Path\To\ISCC.exe"
#>

[CmdletBinding()]
param(
    [string]$AppVersion,
    [string]$BuildNumber,
    [string]$InnoSetupCompiler,
    [switch]$SkipFlutterBuild,
    [switch]$SkipInnoCompile
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ProjectRoot = $PSScriptRoot
$PubspecPath = Join-Path $ProjectRoot 'pubspec.yaml'
$InstallerScript = Join-Path $ProjectRoot 'installer.iss'
$ReleaseBundleDir = Join-Path $ProjectRoot 'build\windows\x64\runner\Release'
$AppExePath = Join-Path $ReleaseBundleDir 'elite_ring.exe'
$InstallerOutputDir = Join-Path $ProjectRoot 'release\installer'

function Get-PubspecVersion {
    param([string]$Path)

    foreach ($line in Get-Content -LiteralPath $Path) {
        if ($line -match '^\s*version\s*:\s*([0-9A-Za-z.+-]+)\s*(?:#.*)?$') {
            return $Matches[1]
        }
    }

    throw "Could not find a version entry in $Path."
}

function Resolve-InnoSetupCompiler {
    param([string]$RequestedPath)

    if ($RequestedPath) {
        if (Test-Path -LiteralPath $RequestedPath -PathType Leaf) {
            return (Resolve-Path -LiteralPath $RequestedPath).Path
        }

        throw "ISCC.exe was not found at '$RequestedPath'."
    }

    $command = Get-Command 'ISCC.exe' -ErrorAction SilentlyContinue
    if ($command) {
        return $command.Source
    }

    $candidates = @()
    if (${env:ProgramFiles(x86)}) {
        $candidates += Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'
    }
    if ($env:ProgramFiles) {
        $candidates += Join-Path $env:ProgramFiles 'Inno Setup 6\ISCC.exe'
    }

    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path -LiteralPath $candidate -PathType Leaf)) {
            return $candidate
        }
    }

    throw @'
ISCC.exe was not found. Install Inno Setup 6 or pass:
  -InnoSetupCompiler "C:\Path\To\ISCC.exe"
'@
}

function Invoke-CheckedCommand {
    param(
        [string]$FilePath,
        [string[]]$Arguments
    )

    & $FilePath @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "'$FilePath' exited with code $LASTEXITCODE."
    }
}

if (-not (Test-Path -LiteralPath $InstallerScript -PathType Leaf)) {
    throw "installer.iss was not found at $InstallerScript."
}

$pubspecVersion = Get-PubspecVersion -Path $PubspecPath
$versionParts = $pubspecVersion -split '\+', 2
$ResolvedAppVersion = if ($AppVersion) { $AppVersion } else { $versionParts[0] }
$ResolvedBuildNumber = if ($BuildNumber) {
    $BuildNumber
} elseif ($versionParts.Count -gt 1) {
    $versionParts[1]
} else {
    '1'
}

Push-Location $ProjectRoot
try {
    if (-not $SkipFlutterBuild) {
        Invoke-CheckedCommand -FilePath 'flutter' -Arguments @('pub', 'get')

        Invoke-CheckedCommand -FilePath 'flutter' -Arguments @(
            'build',
            'windows',
            '--release',
            '--build-name',
            $ResolvedAppVersion,
            '--build-number',
            $ResolvedBuildNumber
        )
    }

    if (-not (Test-Path -LiteralPath $AppExePath -PathType Leaf)) {
        throw "Release executable was not found at $AppExePath."
    }

    New-Item -ItemType Directory -Path $InstallerOutputDir -Force | Out-Null

    if ($SkipInnoCompile) {
        Write-Host "Skipped Inno Setup compile."
        Write-Host "Release bundle: $ReleaseBundleDir"
        return
    }

    $compiler = Resolve-InnoSetupCompiler -RequestedPath $InnoSetupCompiler
    $sourceDir = (Resolve-Path -LiteralPath $ReleaseBundleDir).Path
    $outputDir = (Resolve-Path -LiteralPath $InstallerOutputDir).Path
    $outputBaseName = "EliteRingSetup-$ResolvedAppVersion"
    $compilerDir = Split-Path -Parent $compiler
    $japaneseMessagesFile = Join-Path $compilerDir 'Languages\Japanese.isl'

    $innoArguments = @(
        "/DAppVersion=$ResolvedAppVersion",
        "/DAppSourceDir=$sourceDir",
        "/O$outputDir",
        "/F$outputBaseName"
    )

    if (Test-Path -LiteralPath $japaneseMessagesFile -PathType Leaf) {
        $innoArguments += '/DJapaneseMessagesFile=compiler:Languages\Japanese.isl'
    }

    $innoArguments += $InstallerScript

    Invoke-CheckedCommand -FilePath $compiler -Arguments $innoArguments

    $installerPath = Join-Path $outputDir "$outputBaseName.exe"
    Write-Host "Installer created: $installerPath"
} finally {
    Pop-Location
}
