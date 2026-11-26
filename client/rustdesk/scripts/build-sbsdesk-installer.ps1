param(
    [string]$PackageDirectory
)

$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$distRoot = [IO.Path]::GetFullPath((Join-Path $repoRoot '..\dist'))
$lanConfigDirectory = Join-Path $repoRoot 'res\sbsdesk-lan-config'
$pubspec = Get-Content (Join-Path $repoRoot 'flutter\pubspec.yaml') -Raw
if ($pubspec -notmatch '(?m)^version:\s*([^\s]+)') {
    throw 'Could not read the SBS Desk version from flutter/pubspec.yaml.'
}
$version = $Matches[1]
$fileVersion = $version -replace '\+', '.'

if ([string]::IsNullOrWhiteSpace($PackageDirectory)) {
    $candidate = Get-ChildItem -LiteralPath $distRoot -Directory |
        Where-Object { $_.Name -like "SBSDesk-$version-*-win64" } |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1
    if (-not $candidate) {
        throw "No packaged SBS Desk $version folder was found in '$distRoot'. Run build-sbsdesk-windows.ps1 first."
    }
    $packagePath = $candidate.FullName
} else {
    $packageCandidate = if ([IO.Path]::IsPathRooted($PackageDirectory)) {
        $PackageDirectory
    } else {
        Join-Path $repoRoot $PackageDirectory
    }
    $packagePath = [IO.Path]::GetFullPath($packageCandidate)
}

$distPrefix = $distRoot.TrimEnd('\') + '\'
if (-not $packagePath.StartsWith($distPrefix, [StringComparison]::OrdinalIgnoreCase)) {
    throw "PackageDirectory must be inside '$distRoot'."
}
$requiredFiles = @(
    'SBSDesk.exe',
    'flutter_windows.dll',
    'librustdesk.dll',
    'data\flutter_assets\AssetManifest.bin',
    'LICENSE-AGPL-3.0.txt',
    "SBSDesk-source-$version.zip"
)
foreach ($relativePath in $requiredFiles) {
    if (-not (Test-Path -LiteralPath (Join-Path $packagePath $relativePath))) {
        throw "The package is missing '$relativePath'. Run build-sbsdesk-windows.ps1 first."
    }
}

$lanConfigFile = Join-Path $lanConfigDirectory 'SBS Desk2.toml'
if (-not (Test-Path -LiteralPath $lanConfigFile)) {
    throw "The SBS Desk LAN configuration is missing '$lanConfigFile'."
}

$compiler = Get-Command ISCC.exe -ErrorAction SilentlyContinue
if ($compiler) {
    $compilerPath = $compiler.Source
} else {
    $compilerPath = Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe'
}
if (-not (Test-Path -LiteralPath $compilerPath)) {
    throw 'Inno Setup 6 compiler (ISCC.exe) was not found.'
}

$installerPath = Join-Path $distRoot "SBSDesk-Setup-$version-lan-x64.exe"
$environment = @{
    SBS_DESK_APP_VERSION = $version
    SBS_DESK_FILE_VERSION = $fileVersion
    SBS_DESK_PACKAGE_DIR = $packagePath
    SBS_DESK_DIST_DIR = $distRoot
    SBS_DESK_ICON_FILE = Join-Path $repoRoot 'res\icon.ico'
    SBS_DESK_LAN_CONFIG_FILE = $lanConfigFile
}
$previousEnvironment = @{}
try {
    foreach ($name in $environment.Keys) {
        $previousEnvironment[$name] = [Environment]::GetEnvironmentVariable($name, 'Process')
        [Environment]::SetEnvironmentVariable($name, $environment[$name], 'Process')
    }
    & $compilerPath (Join-Path $PSScriptRoot 'sbsdesk-installer.iss')
    if ($LASTEXITCODE -ne 0) {
        throw "Inno Setup compilation failed with exit code $LASTEXITCODE."
    }
} finally {
    foreach ($name in $previousEnvironment.Keys) {
        [Environment]::SetEnvironmentVariable($name, $previousEnvironment[$name], 'Process')
    }
}

if (-not (Test-Path -LiteralPath $installerPath)) {
    throw "Installer verification failed; '$installerPath' was not created."
}
Write-Host "SBS Desk installer created: $installerPath"
Write-Host "Package source: $packagePath"
