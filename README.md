# App Grab

A Flutter app that collects release files from multiple Flutter projects into one
destination folder, organized by project. Available for Windows (EXE + MSIX),
macOS, Android (APK + App Bundle), iOS, and Web.

## What it does

- **Settings** persist a base folder, destination folder, the optional
  **Project Filter** (space/comma separated names), and the project-relative
  output paths for Windows, APK, AAB, web, `.vscode`, `scripts`, `tool`, and
  `store_listing`. Only Base Folder and Destination Folder have a **Browse**
  button; the output paths can be edited in the same dialog and default to the
  standard Flutter 3.x locations (leave a field empty to use its default):
  `\build\windows\x64\runner\Release`,
  `\build\app\outputs\apk\release\app-release.apk`,
  `\build\app\outputs\bundle\release\app-release.aab`, `\build\web`, `\.vscode`,
  `\scripts`, `\tool`, `\store_listing`. When the Project Filter is set, only
  project folders whose names contain one of the terms are listed.
- **Folders** (a card on the App tab) lists the immediate subfolders of the
  base folder (filtered when a Project Filter is set); tick the projects to
  process, or use Select All / Clear.
- **Only the selected folders are processed**, in Automatic and Manual alike.
  With nothing selected, no step runs and the step reports that no folders are
  selected.
- **Automatic > Proceed** runs the full workflow on the selected folders:
  1. Create `<destination>/<project>` folders
  2. Windows `.exe`, `.msix`, `.dll` (flattened)
  3. Android `.apk` (flattened)
  4. Android `.aab` (flattened)
  5. Web build contents → `<destination>/<project>/web` (structure kept)
  6. Direct `.ps1` files from `scripts`/`tool` and direct `.json` from
     `store_listing` (nested files are skipped)
  7. `store_listing` recursively (structure kept)
  8. `.vscode` JSON files recursively (structure kept)
  9. Play Store icon → web build (see below), when enabled in Settings
  10. Remove empty subfolders in the selected destination project folders
- **Manual** runs any single step on its own, on the same selected folders
  (Create Project Folders is listed last in Manual, first in Automatic).
- **Tabs** (bottom navigation bar; swiping is disabled):
  - **App** – path summary, Folders, Automatic/Manual, and the **Process** card
    with status and a timestamped log.
  - **Help** – explains the workflow in plain language.
  - **Information** – About (app version), **Upload App Data**, **Contact**,
    and **Responses**.
  - **Privacy Policy** – an action, not a page: it opens the policy text in an
    in-app dialog (no network request) over the current tab and leaves the
    current tab unchanged when closed.

App Grab copies files that already exist. It does not build projects, publish
releases, or delete source artifacts. The only network upload is the small app
metadata report (see below).

## Destination layout

| Source | Destination |
|---|---|
| `build/windows/x64/runner/Release/**/*.exe\|.msix\|.dll` | `<project>/*` (flattened) |
| `build/app/outputs/apk/release/**/*.apk` | `<project>/*` (flattened) |
| `build/app/outputs/bundle/release/**/*.aab` | `<project>/*` (flattened) |
| `build/web/**` | `<project>/web/**` |
| `scripts/*.ps1`, `tool/*.ps1` | `<project>/scripts\|tool/*` |
| `store_listing/*.json` | `<project>/store_listing/*` |
| `store_listing/**` | `<project>/store_listing/**` |
| `.vscode/**/*.json` | `<project>/.vscode/**` |

APK and AAB settings are file paths; App Grab searches their parent folders.
The Windows output may be given as the `Release` folder itself or as a file
path inside it; the folder is searched recursively either way. Copies replace
same-path destination files, and flattened duplicate names overwrite one
another.

**Play Store icons:** configurable in Settings under **Copy Play Store Icons to
Web**: an on/off switch (when off, the step is skipped in Automatic and its
Manual button is hidden), the icon folder suffix (default `-icons`), the icon
source path inside the icon folder (default
`\android\play-store\512x512.png`), the icon file name written into the web
folders (default `512x512.png`), an optional web build subfolder, and the
destination web subfolder (default `\web`). The app icons folder must lead with
the same folder name as the app and sit in the same upper folder as the app
(for example, `MyApp` and `MyApp-icons` side by side). Only immediate subfolders
of the base folder are considered. The matching project must be selected and
have `build/web`. The step writes the icon into the source web build and the
destination web folder; unselected projects are left untouched.

**Store listing folder:** `store_listing` should be created inside each app
folder and contain the text documents that describe the app (for example,
`google_play_short_description.txt` and `google_play_full_description.txt`).
The Store Listing copy step copies that folder, including nested files, to
`<destination>/<project>/store_listing`.

**Clean Folders** only removes empty subfolders inside the destination project
folders of the selected projects (including an empty project folder). It never
removes the destination itself and never touches unselected projects.

## Internet features (kept working)

- **Upload App Data (Information tab):** `uploadAppData()` in
  `lib/services/app_data_reporter.dart` POSTs the same four fields to
  `appdata.php` (10 s timeout) and reports the server's plain-text result; the
  server writes the public `appdata.csv`. `fetchAppDataCsv()` reads that CSV.
- **Startup report:** `unawaited(postAppData())` in `lib/main.dart` POSTs
  `developer`, `appName`, `packageName`, and `buildDate` (form-urlencoded, 10 s
  timeout, best-effort) to `https://stefanronnkvist.com/appdata.php`. Public
  output: `https://stefanronnkvist.com/appdata.csv`. See
  `assets/APPDATA_REPORTING.md`.
- **Contact:** opens `https://stefanronnkvist.com/contact.php`.
- **Privacy Policy:** the Privacy Policy tab opens an in-app dialog
  (`showPrivacyPolicy(context)` in `lib/widgets/privacy_policy_tab.dart`) with
  the policy text and an App information tile (programmer, package name,
  version, date updated) built from `lib/app/app_metadata.dart`. It makes no
  network request and does not switch tabs.
- **Responses:** fetches and parses `https://stefanronnkvist.com/submissions.csv`.

## Project structure

```
lib/
  main.dart                        Entry point (startup report + runApp)
  app_grab_app.dart                AppGrabRoot, theme, HomeShell (bottom NavigationBar:
                                   App / Help / Information / Privacy Policy), controller scope
  app_grab_config.dart             Settings model, default output paths, Project Filter helpers
  app/
    app_metadata.dart              appDeveloper, appPackageName, appVersion (kept in step by bump-version), resolveBuildDate()
  controllers/
    app_grab_controller.dart       App state, step list, automatic/manual workflow, settings
  pages/
    app_page.dart                  App tab: path summary, folders, automatic/manual, process log
    help_page.dart                 Help tab
    information_page.dart          Information tab: About, Upload App Data, Contact, Responses
  widgets/
    info_cards.dart                InfoCard, BannerCard, KeyValueRow
    privacy_policy_tab.dart        Privacy Policy dialog (privacyPolicySections, showPrivacyPolicy)
    settings_dialog.dart           Settings dialog (Browse for base/destination, output paths,
                                   and Copy Play Store Icons to Web options)
  process/
    process_service.dart           All copy/clean/create operations
    process_step.dart              One named step (label, icon, action)
  services/
    app_data_reporter.dart         Startup report POST, Upload App Data, appdata CSV fetch
    support_service.dart           Contact + Responses CSV
  storage/
    directory_storage.dart         DirectoryStorage interface + path helpers
    directory_storage_io.dart      dart:io implementation + folder picker
    directory_storage_web.dart     Browser stub (no local file access)
    directory_storage_stub.dart    Fallback stub
    platform_storage.dart          Picks the implementation for the platform
    settings_store.dart            SharedPreferences persistence
test/
  app_data_reporter_test.dart      Startup report payload + failure handling
  config_test.dart                 Settings persistence, defaults, Project Filter helpers
  process_service_test.dart        ProcessService with in-memory storage
  io_process_integration_test.dart ProcessService on real temp folders
  widget_test.dart                 Main screen, filter, and manual-step smoke tests
  privacy_policy_test.dart         Privacy Policy dialog sections + metadata tile
store_listing/
  google_play_short_description.txt  Google Play short description
  google_play_full_description.txt   Google Play full description
assets/
  play_store_512.png               App icon (also the MSIX logo)
  APPDATA_REPORTING.md             Startup report handoff/contract doc
scripts/                           Build, version bump, docs audit, and git helper scripts
tool/                              Android release build, preference helpers, icon maker
.vscode/                           Launch config and tasks (version bump, release builds, docs audit)
```

Tests import the app through `package:appgrab/main.dart`, `package:appgrab/storage/directory_storage.dart`, and `package:appgrab/widgets/privacy_policy_tab.dart`.

## Build

```powershell
flutter pub get
flutter analyze
flutter test
powershell -ExecutionPolicy Bypass -File scripts/audit-docs.ps1

flutter build apk --release
flutter build appbundle --release
flutter build windows --release
dart run msix:create --install-certificate false   # Windows MSIX installer (non-interactive)
flutter build web

# On macOS with Xcode:
flutter build macos --release
flutter build ios --release
```

Android release builds are signed with the keystore configured in
`android/key.properties` (`storeFile` uses forward slashes). Keep
`key.properties` and the keystore out of version control.

The MSIX store build (`dart run msix:create --store`) must carry the Partner
Center identity, not the Android applicationId: `identity_name`
`55452StefanGustafRonnkvis.AppGrab` and `publisher`
`CN=D86EECB8-9833-4146-BF0B-94BAB034D0E9`. The Store rejects any other name
(and the `Msix Testing` certificate publisher) with "Invalid package identity
name / publisher name". The docs audit checks these two values.

Build outputs:

- `build\app\outputs\flutter-apk\app-release.apk`
- `build\app\outputs\bundle\release\app-release.aab`
- `build\windows\x64\runner\Release\`
- `build\windows\x64\runner\Release\appgrab.msix`
- `build\macos\Build\Products\Release\App Grab.app`
- `build\ios\iphoneos\Runner.app`
- `build\web\`

VS Code tasks in `.vscode/tasks.json` wrap the common flows: version bump
(`scripts/bump-version.ps1`), release builds, the "Google Store" pipeline, and
the docs audit (`scripts/audit-docs.ps1`), which checks README.md, the Help
tab, and `store_listing/` against the app source.

## Platform notes

- **Windows, macOS, iOS, Android** use local filesystem storage and the folder
  picker.
- **Web** runs the same UI but cannot read/write local folders; it shows a
  notice in that environment.
- macOS is sandboxed with user-selected read/write file access and network
  client access (`macos/Runner/*.entitlements`).
- iOS declares file sharing / in-place document access and network access
  (`ios/Runner/Info.plist`).
- iOS and macOS builds require Xcode and CocoaPods on macOS.

## Version

`0.1.73+74`