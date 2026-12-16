param(
    [switch]$OpenReport
)

# Audits Image Resize's user-facing documentation against the app it describes:
#   README.md
#   store_listing/google_play_short_description.txt
#   store_listing/google_play_long_description.txt
#   lib/widgets/help_dialog.dart        (the in-app Help dialog)
#   lib/widgets/help_tab.dart           (the in-app Help tab)
#
# Facts (version, package name, tabs, presets, format support) are read out of
# the source, so the docs cannot quietly drift from the app. Every check writes
# a PASS or FAIL line; the script exits 1 if any check failed, so it can gate a
# build.

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot

# Dotted helpers below (Join-Path $root ...) bind to whatever variable was
# written last, including script variables such as $metadataPath, so pin the
# root and join paths without relying on the provider's automatic variables.
$projectRoot = [System.IO.Path]::GetFullPath($root)
function Join-Root([string]$relative) {
    return [System.IO.Path]::Combine($projectRoot, $relative)
}

function Get-RequiredFile([string]$relative) {
    $path = Join-Root $relative
    if (-not (Test-Path -LiteralPath $path)) {
        throw "$relative was not found at $path"
    }
    return $path
}

function Get-DocText([string]$relative) {
    return (Get-Content -Path (Get-RequiredFile $relative) -Raw)
}

$pubspec = Get-DocText 'pubspec.yaml'
$metadata = Get-DocText 'lib/app/app_metadata.dart'
$main = Get-DocText 'lib/main.dart'
$help = Get-DocText 'lib/widgets/help_dialog.dart'
$helpTab = Get-DocText 'lib/widgets/help_tab.dart'
$presets = Get-DocText 'lib/models/resize_preset.dart'
$imageSource = Get-DocText 'lib/models/image_source.dart'
$service = Get-DocText 'lib/services/image_service.dart'
$readme = Get-DocText 'README.md'
$short = Get-DocText 'store_listing/google_play_short_description.txt'
$full = Get-DocText 'store_listing/google_play_long_description.txt'

$failures = New-Object System.Collections.Generic.List[string]
$checks = New-Object System.Collections.Generic.List[string]

function Add-Check([string]$name, [bool]$passed, [string]$detail) {
    $status = if ($passed) { 'PASS' } else { 'FAIL' }
    $checks.Add("[$status] $name -- $detail")
    if (-not $passed) {
        $failures.Add("$name -- $detail")
    }
}

function Get-QuotedValues([string]$text, [string]$pattern) {
    return [regex]::Matches($text, $pattern) | ForEach-Object { $_.Groups['value'].Value }
}

# --- The app's own facts, read from source -----------------------------------

$versionMatch = [regex]::Match($pubspec, '(?m)^version:\s*(?<name>[0-9]+\.[0-9]+\.[0-9]+)\+(?<build>[0-9]+)\s*$')
if (-not $versionMatch.Success) {
    throw 'Could not read the version from pubspec.yaml'
}
$versionName = $versionMatch.Groups['name'].Value
$versionFull = "$versionName+$($versionMatch.Groups['build'].Value)"

$metadataVersion = [regex]::Match($metadata, "appVersion\s*=\s*'(?<value>[^']*)'")
if (-not $metadataVersion.Success) {
    throw 'Could not read appVersion from lib/app/app_metadata.dart'
}
$metadataVersion = $metadataVersion.Groups['value'].Value

$metadataPackage = [regex]::Match($metadata, "appPackageName\s*=\s*'(?<value>[^']*)'")
if (-not $metadataPackage.Success) {
    throw 'Could not read appPackageName from lib/app/app_metadata.dart'
}
$metadataPackage = $metadataPackage.Groups['value'].Value

# The real applicationId is what ships, so the metadata constant has to match it.
$gradleText = @(
    Get-ChildItem -Path (Join-Root 'android\app') -Filter 'build.gradle*' -File -ErrorAction SilentlyContinue |
        ForEach-Object { Get-Content -Path $_.FullName -Raw }
) -join "`n"
$realPackage = [regex]::Match($gradleText, 'applicationId\s*=\s*["''](?<value>[^"'']+)["'']')
if (-not $realPackage.Success) {
    throw 'Could not read applicationId from android/app/build.gradle(.kts)'
}
$realPackage = $realPackage.Groups['value'].Value

# Top-level navigation tabs, read from the `text: '...'` labels of the tabs in
# the app shell's TabBar (each Tab spans several lines).
$tabLabels = @(Get-QuotedValues ([System.IO.File]::ReadAllText((Get-RequiredFile 'lib/main.dart'))) "\btext:\s*'(?<value>[^']+)'")

# Every label the Help dialog explains ("1. Upload an image", ..., "Tips").
$helpSectionTitles = @(Get-QuotedValues $help "_section\('(?<value>[^']+)'")

# The Help dialog's zip bullets are written as UTF-8 text that Get-Content reads
# back byte-for-byte as Latin-1 ('•' becomes three chars), so normalise to UTF-8
# before looking for folder lines.
$helpUtf8 = [System.Text.Encoding]::UTF8.GetString([System.Text.Encoding]::GetEncoding(28591).GetBytes($help))
$helpTabUtf8 = [System.Text.Encoding]::UTF8.GetString([System.Text.Encoding]::GetEncoding(28591).GetBytes($helpTab))

# Platform groups as they exist in the presets model.
$presetGroups = @(Get-QuotedValues $presets "ResizePresetGroup\('(?<value>[^']+)'")

# Zip roots the presets actually export to, e.g. "android", "ios", "macos",
# "windows" - read from every export path string in the presets model.
$zipRoots = @(
    Get-QuotedValues $presets "'(?<value>(?:android|ios|macos|windows)/[^']*)'" |
        ForEach-Object { ($_ -split '/')[0] } |
        Sort-Object -Unique
)

# Source formats accepted by the picker, and the max side length the app accepts.
$formatMatch = [regex]::Match($service, '_imageExtensions\s*=\s*\[(?<list>[^\]]*)\]')
if (-not $formatMatch.Success) {
    throw 'Could not read the accepted image formats from lib/services/image_service.dart'
}
$formats = @(Get-QuotedValues $formatMatch.Groups['list'].Value "'(?<value>[^']+)'")
$maxSize = [regex]::Match($imageSource, 'maxSize\s*=\s*(?<value>[0-9]+)').Groups['value'].Value

# --- 1. Version and package name are consistent ------------------------------

Add-Check -name 'app_metadata.dart matches pubspec.yaml' `
    -passed ($metadataVersion -eq $versionName) `
    -detail "pubspec $versionName, app_metadata $metadataVersion"
Add-Check -name 'app_metadata.dart matches the Android applicationId' `
    -passed ($metadataPackage -eq $realPackage) `
    -detail "applicationId $realPackage, appPackageName $metadataPackage"
Add-Check -name 'README points at the store listing copy' -passed ($readme -match 'store_listing/') `
    -detail 'README should name the store_listing/ folder'

# The README's project structure map must stay true as files move.
$structureProblems = @()
foreach ($relative in @(
        'lib/app/app_metadata.dart',
        'lib/widgets/help_dialog.dart',
        'lib/controllers/resizer_controller.dart',
        'lib/services/image_service.dart',
        'lib/screens/resizer_screen.dart',
        'scripts/audit-docs.ps1'
    )) {
    $fileName = Split-Path -Leaf $relative
    if (-not (Test-Path -LiteralPath (Join-Root $relative)) -or $readme -notmatch [regex]::Escape($fileName)) {
        $structureProblems += $fileName
    }
}
$structureDetail = if ($structureProblems.Count -eq 0) { 'every listed file exists and is named in README.md' }
    else { "not documented or missing: $($structureProblems -join ', ')" }
Add-Check -name 'README project structure lists the real files' -passed ($structureProblems.Count -eq 0) -detail $structureDetail

# --- 2. Every navigation tab is documented -----------------------------------

$tabProblems = @()
foreach ($tab in $tabLabels) {
    if ($readme -notmatch [regex]::Escape($tab)) {
        $tabProblems += "$tab is a tab in lib/main.dart but is not mentioned in README.md"
    }
    if ($tab -ne 'Resize' -and $full -notmatch [regex]::Escape($tab)) {
        $tabProblems += "$tab is a tab in lib/main.dart but is not mentioned in the store description"
    }
}
$tabDetail = if ($tabLabels.Count -eq 0) { 'no navigation tabs in lib/main.dart' }
    elseif ($tabProblems.Count -eq 0) { "tabs: $($tabLabels -join ', ')" }
    else { $tabProblems -join '; ' }
Add-Check -name 'Every navigation tab is documented' -passed ($tabProblems.Count -eq 0) -detail $tabDetail

# --- 3. The Help dialog explains the workflow --------------------------------

Add-Check -name 'Help dialog has workflow sections' -passed ($helpSectionTitles.Count -ge 4) -detail "$($helpSectionTitles.Count) sections: $($helpSectionTitles -join '; ')"

$helpProblems = @()
foreach ($step in @('Upload an image', 'Save one size', 'Export a full icon pack')) {
    if (-not ($helpSectionTitles -match [regex]::Escape($step))) {
        $helpProblems += "no '$step' section"
    }
}
$helpZipProblems = @()
foreach ($root in $zipRoots) {
    # The help bullets look like  '  • ios/AppIcon-*.png ...' - the bullet glyph is
    # read back as mojibake, so only look for the folder itself.
    if ($helpUtf8 -notmatch ([regex]::Escape($root) + '/')) {
        $helpZipProblems += "zip folder $root/ is not explained"
    }
}
$helpZipDetail = if ($helpZipProblems.Count -eq 0) { "covers $($zipRoots.Count) folders: $($zipRoots -join ', ')" }
    else { $helpZipProblems -join '; ' }
Add-Check -name 'Help dialog lists every zip folder' -passed ($helpZipProblems.Count -eq 0) -detail $helpZipDetail
foreach ($size in @($maxSize)) {
    if ($help -notmatch [regex]::Escape($size)) {
        $helpProblems += "max size $size px is not mentioned"
    }
}
$helpDetail = if ($helpProblems.Count -eq 0) { "covers $($zipRoots.Count) zip folders, max $maxSize px" }
    else { $helpProblems -join '; ' }
Add-Check -name 'Help dialog matches the app behaviour' -passed ($helpProblems.Count -eq 0) -detail $helpDetail

# The Help tab is the fuller guide, so it must carry the same folder map as the dialog.
$helpTabProblems = @()
foreach ($root in $zipRoots) {
    if ($helpTabUtf8 -notmatch ([regex]::Escape($root) + '/')) {
        $helpTabProblems += "zip folder $root/ is not explained"
    }
}
if ($helpTab -notmatch [regex]::Escape($maxSize)) {
    $helpTabProblems += "max size $maxSize px is not mentioned"
}
foreach ($tab in $tabLabels) {
    if ($helpTab -notmatch [regex]::Escape($tab)) {
        $helpTabProblems += "tab $tab is not explained"
    }
}
$helpTabDetail = if ($helpTabProblems.Count -eq 0) { "covers $($zipRoots.Count) zip folders, max $maxSize px, tabs: $($tabLabels -join ', ')" }
    else { $helpTabProblems -join '; ' }
Add-Check -name 'Help tab matches the app behaviour' -passed ($helpTabProblems.Count -eq 0) -detail $helpTabDetail

# --- 4. The store listing does not promise formats or platforms it lacks ------

$storeProblems = @()

# Formats: everything the picker accepts should be advertised, and the copy must
# not name a source format the picker rejects.
$advertisedFormats = @()
foreach ($ext in $formats) {
    $label = switch ($ext) {
        'jpg' { 'JPG' }
        'jpeg' { 'JPEG' }
        'png' { 'PNG' }
        'webp' { 'WebP' }
        'bmp' { 'BMP' }
        'gif' { 'GIF' }
        default { $ext.ToUpperInvariant() }
    }
    if ($full -match "\b$label\b" -or ($label -eq 'JPEG' -and $full -match '\bJPG\b')) {
        $advertisedFormats += $label
    }
}
$requiredFormats = @($formats | ForEach-Object {
        if ($_ -in @('jpg', 'jpeg')) { 'JPG' } else { $_.ToUpperInvariant() }
    } | Sort-Object -Unique)
$missingFormats = @($requiredFormats | Where-Object {
        -not ($advertisedFormats -contains $_ -or ($_ -eq 'JPG' -and $advertisedFormats -contains 'JPEG'))
    })
if ($missingFormats.Count -gt 0) {
    $storeProblems += "formats not advertised: $($missingFormats -join ', ')"
}
foreach ($claim in @(@('HEIC', 'heic'), @('TIFF', 'tiff'), @('AVIF', 'avif'))) {
    if ($full -match "\b$($claim[0])\b" -and $formats -notcontains $claim[1]) {
        $storeProblems += "claims $($claim[0]) but the picker rejects it"
    }
}

# Platforms: the copy may only say it "runs on" the ones the build tasks cover.
# (Describing Android/iOS/macOS/Windows icon *presets* is fine - those export
# paths exist in the app - so only the shipping claim is policed here.)
$tasksPath = Join-Root '.vscode\tasks.json'
$builtPlatforms = @()
if (Test-Path -LiteralPath $tasksPath) {
    $tasksText = (Get-Content -Path $tasksPath -Raw) -replace ',(\s*[}\]])', '$1'
    $tasks = ($tasksText | ConvertFrom-Json).tasks
    if ($null -eq $tasks) { $tasks = @() }
    $taskLines = ($tasks | ForEach-Object { "$($_.label) $($_.command) $($_.args -join ' ')" }) -join "`n"
    foreach ($rule in @(
            @('Android', 'apk|appbundle'),
            @('iOS', 'build ios'),
            @('macOS', 'build macos'),
            @('Web', 'build web'),
            @('Windows', 'build windows|msix')
        )) {
        if ($taskLines -match $rule[1]) { $builtPlatforms += $rule[0] }
    }
}
$runsOn = [regex]::Match($full, 'runs on (?<list>[^.]+)\.')
if ($runsOn.Success) {
    $claimedPlatforms = @(
        [regex]::Matches($runsOn.Groups['list'].Value, 'Android|iOS|macOS|Web|Windows') |
            ForEach-Object { $_.Value }
    )
    foreach ($platform in $claimedPlatforms) {
        if (-not ($builtPlatforms -contains $platform)) {
            $storeProblems += "claims it runs on $platform, but no build task produces it"
        }
    }
}
if ($full -match 'app icon pack for (?<list>[^.]+)\.') {
    # $Matches is overwritten by the inner -notmatch, so copy it out first.
    $headlinePlatforms = $Matches['list']
    # Preset groups that ship icon sizes must be named in the headline.
    foreach ($group in $presetGroups) {
        if ($headlinePlatforms -notmatch "\b$([regex]::Escape($group))\b") {
            $storeProblems += "icon pack headline omits $group"
        }
    }
    if ($headlinePlatforms -notmatch ' and ') {
        $storeProblems += 'icon pack headline does not separate platforms with "and"'
    }
}
if ($zipRoots.Count -gt 0) {
    $unexplainedRoots = @($zipRoots | Where-Object { $full -notmatch "\b$([regex]::Escape($_))\b" })
    if ($unexplainedRoots.Count -gt 0) {
        $storeProblems += "zip folders not explained: $($unexplainedRoots -join ', ')"
    }
}
$storeDetail = if ($storeProblems.Count -eq 0) { "platforms built: $($builtPlatforms -join ', '); formats: $($requiredFormats -join ', ')" }
    else { $storeProblems -join '; ' }
Add-Check -name 'Store listing matches the app' -passed ($storeProblems.Count -eq 0) -detail $storeDetail

# --- 7. The Play listing cannot promise iOS, macOS or web builds --------------

$appleCopy = @()
foreach ($platform in @('iOS', 'macOS', 'web')) {
    if ($builtPlatforms -notcontains $platform -and $full -match "(?:runs on|ships? for)[^.]*\b$platform\b") {
        $appleCopy += $platform
    }
}
$appleCopyDetail = if ($appleCopy.Count -eq 0) { "copy stays within: $($builtPlatforms -join ', ')" }
    else { "mentions $($appleCopy -join ', ') but no build task produces them" }
Add-Check -name 'Store listing does not mention unbuilt platforms' -passed ($appleCopy.Count -eq 0) -detail $appleCopyDetail

# Also keep the README honest: it may only list platforms the build tasks produce.
$readmePlatforms = @(
    Get-QuotedValues ([System.IO.File]::ReadAllText((Get-RequiredFile 'README.md'))) '(?m)^\|\s*(?<value>Android|iOS|macOS|Web|Windows)[^|]*\|'
) | Sort-Object -Unique
$readmeExtras = @($readmePlatforms | Where-Object { $builtPlatforms -notcontains $_ } | Select-Object -Unique)
$readmePlatformDetail = if ($readmeExtras.Count -eq 0) { "build targets: $($readmePlatforms -join ', ')" }
    else { "lists $($readmeExtras -join ', ') but no build task produces them" }
Add-Check -name 'README build table lists only shipped platforms' -passed ($readmeExtras.Count -eq 0) -detail $readmePlatformDetail

# --- 6. Google Play field limits ---------------------------------------------

$shortText = $short.Trim()
Add-Check -name 'Short description fits Google Play' `
    -passed ($shortText.Length -le 80) `
    -detail "$($shortText.Length) of 80 characters used"
Add-Check -name 'Full description fits Google Play' `
    -passed ($full.Trim().Length -le 4000) `
    -detail "$($full.Trim().Length) of 4000 characters used"
Add-Check -name 'Store listing copy is not empty' `
    -passed ($shortText.Length -gt 0 -and $full.Trim().Length -gt 0) `
    -detail 'both store listing files carry copy'

# --- Report ------------------------------------------------------------------

$reportPath = Join-Path $PSScriptRoot '..\build\docs-audit.txt'
$reportPath = [System.IO.Path]::GetFullPath($reportPath)
$reportDirectory = Split-Path -Parent $reportPath
if (-not (Test-Path $reportDirectory)) {
    New-Item -ItemType Directory -Path $reportDirectory -Force | Out-Null
}
$report = @(
    'Image Resize documentation audit'
    "Generated: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
    "App version: $versionFull"
    "Package name: $realPackage"
    ''
) + $checks
Set-Content -Path $reportPath -Value $report

$checks | ForEach-Object { Write-Host $_ }
Write-Host ''
Write-Host "Report written to $reportPath"

if ($OpenReport) {
    Start-Process notepad.exe -ArgumentList $reportPath
}

if ($failures.Count -gt 0) {
    Write-Host ''
    Write-Host "Documentation is out of step with the app in $($failures.Count) place(s):" -ForegroundColor Yellow
    $failures | ForEach-Object { Write-Host "  - $_" -ForegroundColor Yellow }
    exit 1
}

Write-Host 'Documentation matches the app.' -ForegroundColor Green
