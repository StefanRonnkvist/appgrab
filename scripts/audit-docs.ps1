param(
    [switch]$OpenReport
)

# Audits App Grab's user-facing documentation against the app it describes:
#   README.md
#   store_listing/google_play_short_description.txt
#   store_listing/google_play_full_description.txt
#   lib/pages/help_page.dart            (the in-app Help tab)
#
# Facts (version, package name, tabs, collected formats, selected-folders
# behaviour) are read out of the source, so the docs cannot quietly drift from
# the app. Every check writes a PASS or FAIL line; the script exits 1 if any
# check failed, so it can gate a build.

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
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
$reporter = Get-DocText 'lib/services/app_data_reporter.dart'
$shell = Get-DocText 'lib/app_grab_app.dart'
$helpTab = Get-DocText 'lib/pages/help_page.dart'
$service = Get-DocText 'lib/process/process_service.dart'
$controller = Get-DocText 'lib/controllers/app_grab_controller.dart'
$readme = Get-DocText 'README.md'
$metadata = Get-DocText 'lib/app/app_metadata.dart'
$short = Get-DocText 'store_listing/google_play_short_description.txt'
$full = Get-DocText 'store_listing/google_play_full_description.txt'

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

$msixMatch = [regex]::Match($pubspec, '(?m)^\s*msix_version:\s*(?<value>[0-9.]+)\s*$')
if (-not $msixMatch.Success) {
    throw 'Could not read msix_version from pubspec.yaml'
}
$msixVersion = $msixMatch.Groups['value'].Value

$reportedPackage = [regex]::Match($reporter, "appPackageName\s*=\s*'(?<value>[^']*)'")
if (-not $reportedPackage.Success) {
    throw 'Could not read appPackageName from lib/services/app_data_reporter.dart'
}
$reportedPackage = $reportedPackage.Groups['value'].Value

$msixIdentity = [regex]::Match($pubspec, '(?m)^\s*identity_name:\s*(?<value>\S+)\s*$')
if (-not $msixIdentity.Success) {
    throw 'Could not read msix identity_name from pubspec.yaml'
}
$msixIdentity = $msixIdentity.Groups['value'].Value

$msixPublisher = [regex]::Match($pubspec, '(?m)^\s*publisher:\s*(?<value>[^#]+?)\s*$')
if (-not $msixPublisher.Success) {
    throw 'Could not read msix publisher from pubspec.yaml'
}
# The msix package writes the value as-is; strip the quotes YAML uses when the CN has commas.
$msixPublisher = $msixPublisher.Groups['value'].Value.Trim().Trim('"', "'")

# The real applicationId is what ships, so the reported package name must match.
$gradleText = @(
    Get-ChildItem -Path (Join-Root 'android\app') -Filter 'build.gradle*' -File -ErrorAction SilentlyContinue |
        ForEach-Object { Get-Content -Path $_.FullName -Raw }
) -join "`n"
$realPackage = [regex]::Match($gradleText, 'applicationId\s*=\s*["''](?<value>[^"'']+)["'']')
if (-not $realPackage.Success) {
    throw 'Could not read applicationId from android/app/build.gradle(.kts)'
}
$realPackage = $realPackage.Groups['value'].Value

# Top-level navigation tabs, read from the NavigationDestination labels.
$tabLabels = @(Get-QuotedValues $shell "NavigationDestination\([\s\S]*?label:\s*'(?<value>[^']+)'")
if ($tabLabels.Count -eq 0) {
    throw 'Could not read any navigation tab labels from lib/app_grab_app.dart'
}

# Every Help card title.
$helpTitles = @(Get-QuotedValues $helpTab "title:\s*'(?<value>[^']+)'")

# Collected file extensions, read from the ProcessService method bodies.
$windowsExtensions = @(Get-QuotedValues ([regex]::Match($service, '_windowsExtensions\s*=\s*<String>\[(?<list>[^\]]*)\]').Groups['list'].Value) "'(?<value>\.[a-z0-9]+)'")
$collectedExtensions = @($windowsExtensions + @('.apk', '.aab', '.ps1', '.json')) | Sort-Object -Unique

# --- 1. Version and package identity are consistent --------------------------

$expectedMsix = "$versionName.0"
Add-Check -name 'msix_version matches pubspec version' `
    -passed ($msixVersion -eq $expectedMsix) `
    -detail "pubspec $versionName, msix_version $msixVersion"
# A Microsoft Store (--store) MSIX must carry the Partner Center identity, which is
# NOT the Android applicationId. The 55452 prefix is the publisher account id used by
# every App Grab store submission; the placeholder identity is rejected on upload.
Add-Check -name 'msix identity_name is the Partner Center identity' `
    -passed ($msixIdentity -eq '55452StefanGustafRonnkvis.AppGrab') `
    -detail "identity_name $msixIdentity (expected 55452StefanGustafRonnkvis.AppGrab, not $realPackage)"
Add-Check -name 'msix publisher is the Partner Center publisher' `
    -passed ($msixPublisher -eq 'CN=D86EECB8-9833-4146-BF0B-94BAB034D0E9') `
    -detail "publisher $msixPublisher (expected CN=D86EECB8-9833-4146-BF0B-94BAB034D0E9)"
Add-Check -name 'app_data_reporter package matches the Android applicationId' `
    -passed ($reportedPackage -eq $realPackage) `
    -detail "applicationId $realPackage, appPackageName $reportedPackage"
$metadataVersionMatch = [regex]::Match($metadata, "(?m)^const\s+String\s+appVersion\s*=\s*'(?<value>[^']*)';")
$metadataVersion = if ($metadataVersionMatch.Success) { $metadataVersionMatch.Groups['value'].Value } else { '<missing>' }
Add-Check -name 'app_metadata appVersion matches pubspec.yaml' `
    -passed ($metadataVersion -eq $versionName) `
    -detail "pubspec $versionName, app_metadata $metadataVersion"
Add-Check -name 'README version matches pubspec.yaml' `
    -passed ($readme -match [regex]::Escape("``$versionFull``")) `
    -detail "README should state version ``$versionFull``"
Add-Check -name 'README points at the store listing copy' -passed ($readme -match 'store_listing/') `
    -detail 'README should name the store_listing/ folder'

# The README's project structure map must stay true as files move.
$structureProblems = @()
foreach ($relative in @(
        'lib/main.dart',
        'lib/app_grab_app.dart',
        'lib/app_grab_config.dart',
        'lib/app/app_metadata.dart',
        'lib/controllers/app_grab_controller.dart',
        'lib/pages/app_page.dart',
        'lib/pages/help_page.dart',
        'lib/pages/information_page.dart',
        'lib/widgets/info_cards.dart',
        'lib/widgets/privacy_policy_tab.dart',
        'lib/widgets/settings_dialog.dart',
        'lib/process/process_service.dart',
        'lib/process/process_step.dart',
        'lib/services/app_data_reporter.dart',
        'lib/services/support_service.dart',
        'lib/storage/directory_storage.dart',
        'lib/storage/directory_storage_io.dart',
        'lib/storage/directory_storage_web.dart',
        'lib/storage/directory_storage_stub.dart',
        'lib/storage/platform_storage.dart',
        'lib/storage/settings_store.dart',
        'test/app_data_reporter_test.dart',
        'test/config_test.dart',
        'test/process_service_test.dart',
        'test/io_process_integration_test.dart',
        'test/widget_test.dart',
        'test/privacy_policy_test.dart',
        'scripts/audit-docs.ps1',
        'store_listing/google_play_short_description.txt',
        'store_listing/google_play_full_description.txt',
        'assets/APPDATA_REPORTING.md'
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
        $tabProblems += "$tab is a tab in lib/app_grab_app.dart but is not mentioned in README.md"
    }
    if ($helpTab -notmatch [regex]::Escape($tab)) {
        $tabProblems += "$tab is a tab in lib/app_grab_app.dart but is not explained in the Help tab"
    }
}
$tabDetail = if ($tabLabels.Count -eq 0) { 'no navigation tabs in lib/app_grab_app.dart' }
    elseif ($tabProblems.Count -eq 0) { "tabs: $($tabLabels -join ', ')" }
    else { $tabProblems -join '; ' }
Add-Check -name 'Every navigation tab is documented' -passed ($tabProblems.Count -eq 0) -detail $tabDetail

# --- 3. The Help tab explains the workflow -----------------------------------

$helpProblems = @()
foreach ($title in @(
        'What App Grab does',
        'Platforms',
        '1. Set paths in Settings',
        '2. Optional Project Filter',
        '3. Build outputs first',
        '4. Select folders on the App tab',
        '5. Run Automatic or Manual',
        'Destination layout',
        'Process card',
        'Play Store icons',
        'File safety and progress',
        'Internet features'
    )) {
    if (-not ($helpTitles -match [regex]::Escape($title))) {
        $helpProblems += "no '$title' card"
    }
}
$helpDetail = if ($helpProblems.Count -eq 0) { "$($helpTitles.Count) cards: $($helpTitles -join '; ')" }
    else { $helpProblems -join '; ' }
Add-Check -name 'Help tab has every expected card' -passed ($helpProblems.Count -eq 0) -detail $helpDetail

# --- 4. Every collected output type is documented ----------------------------

$docProblems = @()
foreach ($ext in $collectedExtensions) {
    $label = $ext.TrimStart('.').ToUpperInvariant()
    if ($readme -notmatch ([regex]::Escape($ext))) {
        $docProblems += "README does not mention $ext"
    }
    if ($helpTab -notmatch ([regex]::Escape($ext))) {
        $docProblems += "Help tab does not mention $ext"
    }
    if ($full -notmatch ([regex]::Escape($label))) {
        $docProblems += "store description does not mention $label"
    }
}
$docDetail = if ($docProblems.Count -eq 0) { "covers: $($collectedExtensions -join ', ')" }
    else { $docProblems -join '; ' }
Add-Check -name 'Every collected output type is documented' -passed ($docProblems.Count -eq 0) -detail $docDetail

# --- 5. The selected-folders-only rule is documented everywhere --------------

$selectionProblems = @()
foreach ($doc in @(
        @('README.md', $readme),
        @('Help tab', $helpTab),
        @('store description', $full)
    )) {
    $name = $doc[0]
    $text = $doc[1]
    if ($text -notmatch 'selected') {
        $selectionProblems += "$name does not explain that only selected folders are processed"
    }
    if ($text -match 'regardless of selection' -or $text -match 'scans the whole (Base Folder|destination)') {
        $selectionProblems += "$name still describes processing all folders"
    }
}
$selectionDetail = if ($selectionProblems.Count -eq 0) { 'README, Help, and store copy all say selected folders only' }
    else { $selectionProblems -join '; ' }
Add-Check -name 'Selected-folders-only rule is documented' -passed ($selectionProblems.Count -eq 0) -detail $selectionDetail

# The controller must pass the selection to every step.
$unselectedStep = @(Get-QuotedValues $controller 'ProcessStep\([\s\S]*?_service\.(?<value>createProjectFolders|copyWindows|copyApk|copyAab|copyWeb|copyScriptsAndTool|copyStoreListing|copyJsonFiles|copyPlayStoreIconsToWeb|cleanFolders)\(config, projects\)')
$stepCount = [regex]::Matches($controller, 'ProcessStep\(').Count
Add-Check -name 'Every workflow step receives the selected projects' `
    -passed ($stepCount -gt 0 -and $unselectedStep.Count -eq $stepCount) `
    -detail "$($unselectedStep.Count) of $stepCount steps pass (config, projects)"

# --- 6. The internet features are still wired up -----------------------------

$internetProblems = @()
$main = Get-DocText 'lib/main.dart'
if ($main -notmatch 'postAppData\(\)') { $internetProblems += 'main.dart does not call postAppData()' }
if ($reporter -notmatch 'https://stefanronnkvist\.com/appdata\.php') { $internetProblems += 'appdata endpoint changed' }
$support = Get-DocText 'lib/services/support_service.dart'
if ($support -notmatch 'https://stefanronnkvist\.com/contact\.php') { $internetProblems += 'contact URL changed' }
if ($support -notmatch 'https://stefanronnkvist\.com/submissions\.csv') { $internetProblems += 'submissions URL changed' }
$internetDetail = if ($internetProblems.Count -eq 0) { 'startup report, contact, and responses endpoints present' }
    else { $internetProblems -join '; ' }
Add-Check -name 'Internet features are still wired up' -passed ($internetProblems.Count -eq 0) -detail $internetDetail

# --- 7. Google Play field limits ---------------------------------------------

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
    'App Grab documentation audit'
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
