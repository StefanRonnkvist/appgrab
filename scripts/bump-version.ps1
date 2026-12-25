param(
    [int]$PatchIncrement = 1,
    [switch]$NoGit
)

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$pubspecPath = Join-Path $root 'pubspec.yaml'

if (-not (Test-Path $pubspecPath)) {
    throw "pubspec.yaml was not found at $pubspecPath"
}

$lines = Get-Content -Path $pubspecPath
$versionUpdated = $false
$msixUpdated = $false
$major = 0
$minor = 0
$patch = 0
$build = 0
$newPatch = 0

for ($i = 0; $i -lt $lines.Count; $i++) {
    $line = $lines[$i]

    if ($line -match '^version:\s*([0-9]+)\.([0-9]+)\.([0-9]+)\+([0-9]+)\s*$') {
        $major = [int]$Matches[1]
        $minor = [int]$Matches[2]
        $patch = [int]$Matches[3]
        $build = [int]$Matches[4] + 1
        $newPatch = $patch + $PatchIncrement
        $newVersion = "$major.$minor.$newPatch+$build"
        $lines[$i] = "version: $newVersion"
        $versionUpdated = $true
    }
    elseif ($line -match '^  msix_version:\s*([0-9]+)\.([0-9]+)\.([0-9]+)\.([0-9]+)\s*$') {
        # Microsoft Store requires the revision (4th) number to be 0.
        $newMsixVersion = "$major.$minor.$newPatch.0"
        if (-not $versionUpdated) {
            $newMsixVersion = "$major.$minor.$($patch + $PatchIncrement).0"
        }
        $lines[$i] = "  msix_version: $newMsixVersion"
        $msixUpdated = $true
    }
}

if (-not $versionUpdated) {
    throw "Could not find a Flutter version line in pubspec.yaml"
}

if (-not $msixUpdated) {
    # Microsoft Store requires the revision (4th) number to be 0.
    $newMsixVersion = "$major.$minor.$newPatch.0"
    $lines += "msix_config:"
    $lines += "  msix_version: $newMsixVersion"
}

Set-Content -Path $pubspecPath -Value ($lines -join [Environment]::NewLine)

# Keep the Dart-side copy of the version in step (shown in the Privacy Policy).
$metadataPath = Join-Path $root 'lib\app\app_metadata.dart'
if (Test-Path $metadataPath) {
    $metadata = Get-Content -Path $metadataPath -Raw
    $appVersionPattern = "(?m)^const\s+String\s+appVersion\s*=\s*'[^']*';"
    if ($metadata -notmatch $appVersionPattern) {
        throw "Could not find the appVersion constant in $metadataPath"
    }
    $updatedMetadata = [regex]::Replace(
        $metadata,
        $appVersionPattern,
        "const String appVersion = '$major.$minor.$newPatch';"
    )
    Set-Content -Path $metadataPath -Value $updatedMetadata -NoNewline
}

# Keep README.md's version line in step when it states one.
$readmePath = Join-Path $root 'README.md'
$newFlutterVersion = "$major.$minor.$newPatch+$build"
if (Test-Path $readmePath) {
    $readme = Get-Content -Path $readmePath -Raw
    $updatedReadme = [regex]::Replace(
        $readme,
        "(?m)^``[0-9]+\.[0-9]+\.[0-9]+\+[0-9]+``\s*$",
        "``$newFlutterVersion``"
    )
    if ($updatedReadme -ne $readme) {
        Set-Content -Path $readmePath -Value $updatedReadme -NoNewline
    }
}

$androidPropsPath = Join-Path $root 'android/local.properties'
if (Test-Path $androidPropsPath) {
    $androidLines = Get-Content -Path $androidPropsPath
    $versionNameUpdated = $false
    $versionCodeUpdated = $false

    for ($i = 0; $i -lt $androidLines.Count; $i++) {
        if ($androidLines[$i] -match '^flutter.versionName=') {
            $androidLines[$i] = "flutter.versionName=$major.$minor.$newPatch"
            $versionNameUpdated = $true
        }
        elseif ($androidLines[$i] -match '^flutter.versionCode=') {
            $androidLines[$i] = "flutter.versionCode=$build"
            $versionCodeUpdated = $true
        }
    }

    if (-not $versionNameUpdated) {
        $androidLines += "flutter.versionName=$major.$minor.$newPatch"
    }

    if (-not $versionCodeUpdated) {
        $androidLines += "flutter.versionCode=$build"
    }

    Set-Content -Path $androidPropsPath -Value ($androidLines -join [Environment]::NewLine)
}

$androidVersionName = "$major.$minor.$newPatch"
$androidVersionCode = $build
$msixVersion = "$major.$minor.$newPatch.0"

Write-Host "Flutter version: $androidVersionName+$androidVersionCode"
Write-Host "Android versionName: $androidVersionName"
Write-Host "Android versionCode: $androidVersionCode"
Write-Host "MSIX version: $msixVersion"

if (-not $NoGit) {
    $ErrorActionPreference = 'Continue'
    $gitOutput = git -C $root rev-parse --show-toplevel 2>&1
    $ErrorActionPreference = 'Stop'
    $gitRoot = if ($LASTEXITCODE -eq 0) { [string]$gitOutput } else { $null }
    if ($LASTEXITCODE -eq 0 -and $gitRoot) {
        $gitStatus = git -C $root status --short 2>&1
        if ($gitStatus) {
            git -C $root add pubspec.yaml android/local.properties README.md lib/app/app_metadata.dart
            if ($LASTEXITCODE -eq 0) {
                git -C $root commit -m "Bump app version to $major.$minor.$newPatch+$build" --no-verify
            }
        }
    }
}
