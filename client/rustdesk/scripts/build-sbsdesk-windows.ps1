param(
    [string]$OutputDirectory,
    [string]$PuroEnvironment = 'nexus',
    [switch]$SkipBuild,
    [switch]$CreateZip,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$flutterRoot = Join-Path $repoRoot 'flutter'
$releaseDirectory = Join-Path $flutterRoot 'build\windows\x64\runner\Release'
$licensePath = Join-Path $repoRoot 'LICENCE'
$pubspec = Get-Content (Join-Path $flutterRoot 'pubspec.yaml') -Raw
if ($pubspec -notmatch '(?m)^version:\s*([^\s]+)') {
    throw 'Could not read the SBS Desk version from flutter/pubspec.yaml.'
}
$version = $Matches[1]

$distRoot = [IO.Path]::GetFullPath((Join-Path $repoRoot '..\dist'))
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path $distRoot "SBSDesk-$version-win64"
}
$outputCandidate = if ([IO.Path]::IsPathRooted($OutputDirectory)) {
    $OutputDirectory
} else {
    Join-Path $repoRoot $OutputDirectory
}
$outputPath = [IO.Path]::GetFullPath($outputCandidate)
$distPrefix = $distRoot.TrimEnd('\') + '\'
if (-not $outputPath.StartsWith($distPrefix, [StringComparison]::OrdinalIgnoreCase)) {
    throw "OutputDirectory must be inside '$distRoot'."
}

if (-not $SkipBuild) {
    Push-Location $flutterRoot
    try {
        if (Get-Command puro -ErrorAction SilentlyContinue) {
            & puro --env $PuroEnvironment flutter build windows --release
        } elseif (Get-Command flutter -ErrorAction SilentlyContinue) {
            & flutter build windows --release
        } else {
            throw 'Neither Puro nor Flutter was found on PATH.'
        }
        if ($LASTEXITCODE -ne 0) {
            throw "Flutter Windows release build failed with exit code $LASTEXITCODE."
        }
    } finally {
        Pop-Location
    }
}

$requiredFiles = @(
    'rustdesk.exe',
    'flutter_windows.dll',
    'librustdesk.dll',
    'data\flutter_assets\AssetManifest.bin'
)
foreach ($relativePath in $requiredFiles) {
    if (-not (Test-Path -LiteralPath (Join-Path $releaseDirectory $relativePath))) {
        throw "Missing release dependency: $relativePath. Build Windows first."
    }
}
if (-not (Test-Path -LiteralPath $licensePath)) {
    throw 'The repository AGPL license file (LICENCE) is missing.'
}

New-Item -ItemType Directory -Path $distRoot -Force | Out-Null
$stagingPath = Join-Path $distRoot ".SBSDesk-stage-$PID"
$sourcePath = Join-Path $stagingPath 'source-tree'
$sourceZip = Join-Path $stagingPath "SBSDesk-source-$version.zip"
$backupPath = Join-Path $distRoot ".SBSDesk-backup-$PID"

if (Test-Path -LiteralPath $stagingPath) {
    Remove-Item -LiteralPath $stagingPath -Recurse -Force
}
New-Item -ItemType Directory -Path $stagingPath | Out-Null
$outputMovedToBackup = $false

try {
    Copy-Item -Path (Join-Path $releaseDirectory '*') -Destination $stagingPath -Recurse -Force
    Rename-Item -LiteralPath (Join-Path $stagingPath 'rustdesk.exe') -NewName 'SBSDesk.exe'
    Copy-Item -LiteralPath $licensePath -Destination (Join-Path $stagingPath 'LICENSE-AGPL-3.0.txt')

    @"
SBS Desk $version — portable Windows x64 build

Run SBSDesk.exe to start the client. This folder contains the Flutter runtime,
RustDesk-derived engine, and native plugins required by the application.

This is a portable test build. It does not install a Windows service, create
shortcuts, or include a configured relay server. Both computers must be able
to reach the same configured RustDesk-compatible server to establish a session.

The application is based on open-source components. See LICENSE-AGPL-3.0.txt
and SBSDesk-source-$version.zip for the corresponding source tree.
"@ | Set-Content -LiteralPath (Join-Path $stagingPath 'LEIA-ME-SBS-DESK.txt') -Encoding utf8

    New-Item -ItemType Directory -Path $sourcePath | Out-Null
    $sourceRepo = Join-Path $sourcePath 'sbsdesk'
    $robocopyArgs = @(
        $repoRoot,
        $sourceRepo,
        '/E',
        '/COPY:DAT',
        '/DCOPY:DAT',
        '/R:1',
        '/W:1',
        '/NFL',
        '/NDL',
        '/NJH',
        '/NJS',
        '/NP',
        '/XD',
        (Join-Path $repoRoot '.git'),
        (Join-Path $repoRoot 'target'),
        (Join-Path $repoRoot 'installed'),
        (Join-Path $flutterRoot 'build'),
        (Join-Path $flutterRoot '.dart_tool'),
        (Join-Path $repoRoot 'bridge-artifact-unpack'),
        '.git',
        'ephemeral',
        '/XF',
        (Join-Path $repoRoot 'bridge-artifact.zip'),
        (Join-Path $repoRoot 'libs\hbb_common\.git'),
        '.git'
    )
    & robocopy @robocopyArgs
    if ($LASTEXITCODE -gt 7) {
        throw "Failed to stage source code (robocopy exit code $LASTEXITCODE)."
    }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::CreateFromDirectory(
        $sourcePath,
        $sourceZip,
        [IO.Compression.CompressionLevel]::Optimal,
        $false
    )
    Remove-Item -LiteralPath $sourcePath -Recurse -Force

    if (Test-Path -LiteralPath $outputPath) {
        if (-not $Force) {
            throw "Output already exists: '$outputPath'. Re-run with -Force to replace it."
        }
        Move-Item -LiteralPath $outputPath -Destination $backupPath
        $outputMovedToBackup = $true
    }
    Move-Item -LiteralPath $stagingPath -Destination $outputPath
    if ($outputMovedToBackup) {
        Remove-Item -LiteralPath $backupPath -Recurse -Force
    }
} catch {
    if ($outputMovedToBackup -and
        (Test-Path -LiteralPath $backupPath) -and
        -not (Test-Path -LiteralPath $outputPath)) {
        Move-Item -LiteralPath $backupPath -Destination $outputPath
    }
    if (Test-Path -LiteralPath $stagingPath) {
        Remove-Item -LiteralPath $stagingPath -Recurse -Force
    }
    throw
}

$packagedFiles = @(
    (Join-Path $outputPath 'SBSDesk.exe'),
    (Join-Path $outputPath 'flutter_windows.dll'),
    (Join-Path $outputPath 'librustdesk.dll'),
    (Join-Path $outputPath 'data\flutter_assets\AssetManifest.bin'),
    (Join-Path $outputPath "SBSDesk-source-$version.zip"),
    (Join-Path $outputPath 'LICENSE-AGPL-3.0.txt')
)
foreach ($file in $packagedFiles) {
    if (-not (Test-Path -LiteralPath $file)) {
        throw "Packaging verification failed; missing '$file'."
    }
}

if ($CreateZip) {
    $archivePath = Join-Path $distRoot "SBSDesk-$version-win64.zip"
    $archiveStage = Join-Path $distRoot ".SBSDesk-archive-$PID.zip"
    if ((Test-Path -LiteralPath $archivePath) -and -not $Force) {
        throw "Archive already exists: '$archivePath'. Re-run with -Force to replace it."
    }
    if (Test-Path -LiteralPath $archiveStage) {
        Remove-Item -LiteralPath $archiveStage -Force
    }
    [IO.Compression.ZipFile]::CreateFromDirectory(
        $outputPath,
        $archiveStage,
        [IO.Compression.CompressionLevel]::Optimal,
        $false
    )
    Move-Item -LiteralPath $archiveStage -Destination $archivePath -Force
    if (-not (Test-Path -LiteralPath $archivePath)) {
        throw "Archive verification failed: '$archivePath' was not created."
    }
    Write-Host "ZIP package: $archivePath"
}

Write-Host "SBS Desk portable package created: $outputPath"
Write-Host "Version: $version"
Write-Host "Executable: $(Join-Path $outputPath 'SBSDesk.exe')"
