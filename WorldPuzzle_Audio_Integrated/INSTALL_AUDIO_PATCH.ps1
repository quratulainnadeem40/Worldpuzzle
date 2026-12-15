$ErrorActionPreference = "Stop"

$ProjectRoot = "C:\Users\amc\Desktop\world_puzzle_game"
$PatchRoot = Join-Path $PSScriptRoot "updated_source"

if (-not (Test-Path -LiteralPath $ProjectRoot -PathType Container)) {
    throw "Project folder not found: $ProjectRoot"
}
if (-not (Test-Path -LiteralPath (Join-Path $PatchRoot "lib\service\audio_manager.dart"))) {
    throw "Patch source not found. Extract the complete ZIP before running this installer."
}

$Files = @(
    "lib\main.dart",
    "lib\service\audio_manager.dart",
    "lib\service\feedback_service.dart",
    "lib\service\storage_service.dart",
    "lib\service\app_route_observer.dart",
    "lib\model\hub_modal.dart",
    "lib\screens\spalsh_screen.dart",
    "lib\screens\home_screen.dart",
    "lib\screens\rewards_and_more_screen.dart",
    "lib\screens\game_play_screen.dart",
    "lib\screens\level_map_screen.dart"
)

$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$ProjectParent = Split-Path -Parent $ProjectRoot
$BackupRoot = Join-Path $ProjectParent "backup_audio_integration_$Timestamp"
New-Item -ItemType Directory -Path $BackupRoot -Force | Out-Null

Write-Host "Creating backup: $BackupRoot" -ForegroundColor Cyan
foreach ($RelativePath in $Files) {
    $ExistingFile = Join-Path $ProjectRoot $RelativePath
    if (Test-Path -LiteralPath $ExistingFile -PathType Leaf) {
        $BackupFile = Join-Path $BackupRoot $RelativePath
        $BackupDirectory = Split-Path -Parent $BackupFile
        New-Item -ItemType Directory -Path $BackupDirectory -Force | Out-Null
        Copy-Item -LiteralPath $ExistingFile -Destination $BackupFile -Force
    }
}

Write-Host "Copying only the audio integration files..." -ForegroundColor Cyan
foreach ($RelativePath in $Files) {
    $SourceFile = Join-Path $PatchRoot $RelativePath
    $DestinationFile = Join-Path $ProjectRoot $RelativePath
    if (-not (Test-Path -LiteralPath $SourceFile -PathType Leaf)) {
        throw "Patch file missing: $SourceFile"
    }
    $DestinationDirectory = Split-Path -Parent $DestinationFile
    New-Item -ItemType Directory -Path $DestinationDirectory -Force | Out-Null
    Copy-Item -LiteralPath $SourceFile -Destination $DestinationFile -Force
}

New-Item -ItemType Directory -Path (Join-Path $ProjectRoot "assets\audio\bgm") -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $ProjectRoot "assets\audio\sfx") -Force | Out-Null

Write-Host ""
Write-Host "Patch copied. Backup: $BackupRoot" -ForegroundColor Green
Write-Host "pubspec.yaml was intentionally not modified." -ForegroundColor Yellow

if (Get-Command flutter -ErrorAction SilentlyContinue) {
    Push-Location $ProjectRoot
    try {
        Write-Host "`nRunning flutter pub get..." -ForegroundColor Cyan
        flutter pub get
        if ($LASTEXITCODE -ne 0) { throw "flutter pub get failed. Your backup is at $BackupRoot" }

        # Format only the newly added observer. Formatting all of lib/ would
        # rewrite unrelated source files and violate the preservation requirement.
        if (Get-Command dart -ErrorAction SilentlyContinue) {
            dart format "lib\service\app_route_observer.dart"
            if ($LASTEXITCODE -ne 0) { throw "dart format failed. Your backup is at $BackupRoot" }
        }

        Write-Host "`nRunning flutter analyze..." -ForegroundColor Cyan
        flutter analyze
        Write-Host "`nRun the game on your device with: flutter run" -ForegroundColor Yellow
    }
    finally {
        Pop-Location
    }
}
else {
    Write-Warning "Flutter SDK not found in PATH. Files were copied, but pub get/analyze were skipped."
    Write-Host "Run these commands manually from the project folder:"
    Write-Host "  flutter pub get"
    Write-Host "  flutter analyze"
    Write-Host "  flutter run"
}

Write-Host "`nInstallation step finished. Device playback still requires the MP3/WAV files from AUDIO_ASSET_MANIFEST.txt." -ForegroundColor Green
