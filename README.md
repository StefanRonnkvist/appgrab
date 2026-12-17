# App Grab

A Flutter app that collects release files from multiple Flutter projects into one
destination folder, organized by project. Available for Windows (EXE + MSIX),
macOS, Android (APK + App Bundle), iOS, and Web.

## What it does

- **Settings** persist a base folder, destination folder, the
  project-relative output paths for Windows, APK, AAB, web, and `.vscode`, and
  an optional **Project Filter** (space/comma separated names). When set, only
  project folders whose names contain one of the terms are listed and collected.
  Base Folder and Destination Folder have a **Browse** button.
- **Folders** (a card on the App tab) lists the immediate subfolders of the
  base folder (filtered when a Project Filter is set); select the projects to
  collect.
- **Automatic > Proceed** runs the full workflow:
  1. Create `<destination>/<project>` folders
  2. Windows `.exe`, `.msix`, `.dll` (flattened)
  3. Android `.apk` (flattened)
  4. Android `.aab` (flattened)
  5. Web build contents → `<destination>/<project>/web` (structure kept)
  6. Direct `.ps1` files from `scripts`/`tool` and direct `.json` from
     `store_listing` (nested files are skipped)
  7. `store_listing` recursively (structure kept)
  8. `.vscode` JSON files recursively (structure kept)
  9. Play Store icon → web build (see below)
  10. Remove empty subfolders in the destination
- **Manual** runs any single step.
- **Help** explains the workflow; **Information** shows the app version, the
  Contact link, and the Responses fetch. Results and progress are shown in the
  **Process** card on the App tab.

App Grab copies files that already exist. It does not build, publish, upload, or
delete source artifacts.

## Destination layout

| Source | Destination |
|---|---|
| `build/windows/x64/runner/Release/**/*.exe\|.msix\|.dll` | `<project>/*` (flattened) |
| `build/app/outputs/apk/release/**/*.apk` | `<project>/*` (flattened) |
| `build/app/outputs/bundle/release/**/*.aab` | `<project>/*` (flattened) |
| `build/web/**` | `<project>/web/**` |
| `scripts/*.ps1`, `tool/*.ps1` | `<project>/scripts|tool/*` |
| `store_listing/*.json` | `<project>/store_listing/*` |
| `store_listing/**` | `<project>/store_listing/**` |
| `.vscode/**/*.json` | `<project>/.vscode/**` |

APK and AAB settings are file paths; App Grab searches their parent folders.
The Windows output may be given as the `Release` folder itself or as a file
path inside it; the folder is searched recursively either way. Copies replace
same-path destination files, and flattened duplicate names overwrite one
another.

**Play Store icons:** a sibling folder whose name contains `-icons` (or legacy
`-incons`) can provide `android/play_store_512.png`. Only immediate subfolders
of the base folder are considered. The matching project must have
`build/web`. The step scans the whole base folder regardless of selection and
writes the icon into the source web build and the destination web folder.

**Clean Folders** scans the whole destination and removes only empty
subfolders; it never removes the destination itself.

## Internet features (kept working)

- **Startup report:** `unawaited(postAppData())` in `lib/main.dart` POSTs
  `developer`, `appName`, `packageName`, and `buildDate` (form-urlencoded, 10 s
  timeout, best-effort) to `https://stefanronnkvist.com/appdata.php`. Public
  output: `https://stefanronnkvist.com/appdata.csv`. See
  `assets/APPDATA_REPORTING.md`.
- **Contact:** opens `https://stefanronnkvist.com/contact.php`.
- **Responses:** fetches and parses `https://stefanronnkvist.com/submissions.csv`.

## Project structure

```
lib/
  main.dart                        Entry point (startup report + runApp) and re-exports
  app_grab_app.dart                Root widget, theme, HomeShell (App/Help/Information tabs)
  app_grab_config.dart             Settings model, defaults, Project Filter helpers
  controllers/
    app_grab_controller.dart       App state, automatic/manual workflow, settings actions
  pages/
    app_page.dart                  App tab: path summary, folders, automatic/manual, log
    help_page.dart                 Help tab
    information_page.dart          Information tab: About, Contact, Responses
  widgets/
    info_cards.dart                InfoCard, BannerCard, KeyValueRow
    settings_dialog.dart           Settings dialog (with Browse for base/destination)
  process/process_service.dart    All copy/clean/create operations
  services/app_data_reporter.dart  Startup report POST
  services/support_service.dart    Contact + Responses CSV
  storage/
    directory_storage.dart         DirectoryStorage interface + helpers
    directory_storage_io.dart      dart:io implementation + folder picker
    directory_storage_web.dart     Browser stub (no local file access)
    directory_storage_stub.dart    Fallback stub
    settings_store.dart            SharedPreferences persistence
test/
  app_data_reporter_test.dart      Startup report payload + failure handling
  config_test.dart                 Settings persistence + Project Filter helpers
  process_service_test.dart        ProcessService with in-memory storage
  io_process_integration_test.dart ProcessService on real temp folders
  widget_test.dart                 Main screen + filter smoke tests
```

`lib/main.dart` re-exports the public widgets and controller so tests and other
files can keep importing `package:appgrab/main.dart`.

## Build

```powershell
flutter pub get
flutter analyze
flutter test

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

Build outputs:

- `build\app\outputs\flutter-apk\app-release.apk`
- `build\app\outputs\bundle\release\app-release.aab`
- `build\windows\x64\runner\Release\`
- `build\windows\x64\runner\Release\appgrab.msix`
- `build\macos\Build\Products\Release\App Grab.app`
- `build\ios\iphoneos\Runner.app`
- `build\web\`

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

`0.1.52+53`
