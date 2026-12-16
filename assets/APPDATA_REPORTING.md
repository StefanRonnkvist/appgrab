# Handoff: add startup app-data reporting to another app

**Audience:** an AI coding agent working in a *different* app repository.
**Goal:** make that app POST its identity/build metadata to
`https://stefanronnkvist.com/appdata.php` once at startup, exactly the way the
Image Resize app does.

Read this whole document before editing anything. The server is already live and
already validated — do not change it, do not add endpoints, do not send extra
fields.

---

## 1. The server contract (fixed, verified against the live host)

| Item | Value |
|---|---|
| URL | `https://stefanronnkvist.com/appdata.php` |
| Method | `POST` only — a `GET` returns **405** `Error: POST required.` |
| Body | `application/x-www-form-urlencoded` (preferred) **or** `application/json` |
| Fields | `developer`, `appName`, `packageName`, `buildDate` |
| Response | Plain text, **not JSON** |
| Public output | `https://stefanronnkvist.com/appdata.csv` (anyone can read it) |

### Fields

| Field | Required | Meaning | Notes |
|---|---|---|---|
| `developer` | yes | Person/entity publishing the app | `''` → 400. Use `Stefan Ronnkvist` for this account's apps. |
| `appName` | yes | Display name, e.g. `Image Resize` | `''` → 400. |
| `packageName` | yes | Reverse-DNS app id, e.g. `com.stefanronnkvist.imageresizer` | **This is the dedupe key.** Must be stable across releases and unique per app. |
| `buildDate` | no | Build date/time | Omitted → server uses now (`gmdate('c')`). Must pass PHP `strtotime()`; unparseable → 400. Send `YYYY-MM-DD`. |

The field names are **camelCase** (`appName`, `packageName`, `buildDate`).
Snake_case (`app_name`, `package_name`, `build_date`) is **not** read by the
server and will produce `400 Error: developer, appName, and packageName are
required.`

### Exact responses

```
200  Success: Processed <packageName> (<appName> by <developer>, build <buildDate>).
400  Error: developer, appName, and packageName are required.
400  Error: Invalid buildDate format.
405  Error: POST required.
500  Error: Unable to access CSV file.
```

Success is `200`. Treat anything else as a failed report, but never surface it
to the user and never block startup.

### Server behaviour you must design around

- `appdata.csv` holds **one row per package name** (matched case-insensitively).
  The row is rewritten only when the incoming `buildDate` is **newer or equal**,
  so:
  - repeated launches of the same build are harmless (same row, same date);
  - an older build never overwrites a newer one;
  - the newest report wins on ties (last writer wins).
- Rows are stored as `developer,app_name,package_name,build_date`.
- The CSV is **publicly downloadable**. Never send personal data, device ids,
  user content, or image bytes — only the four fields above.
- PHP `strtotime()` parses `2026-12-13` as **midnight UTC**. If one app reports
  date-only and another reports full timestamps for the same package, the
  midnight value can lose to a later timestamp on the same day. Use one format
  per app; date-only is recommended.

---

## 2. Procedure for the agent (do these in order)

1. **Read the target app's metadata source of truth.**
   Find where the app name, package/bundle id, version and build date already
   live (e.g. `pubspec.yaml`, `app_metadata.dart`, `AndroidManifest.xml`,
   `Info.plist`, `package.json`). Reuse those values; do **not** hard-code a
   second copy of the package name in the network layer.

2. **Confirm the HTTP client available in the project.**
   Flutter/Dart: `package:http` (already a dependency in sibling apps). Other
   stacks: any HTTP client. Do not add a new heavy dependency just for this.

3. **Create one small module** (e.g. `lib/services/app_data_reporter.dart`) that:
   - holds the endpoint URL as a constant;
   - builds the four-field payload from the app metadata;
   - POSTs form-urlencoded with a **10 second timeout**;
   - returns `Future<bool>` / `bool` — **never throws**, catches all errors;
   - accepts an optional injected client for testing;
   - closes the client only if it created it.

4. **Call it once from app startup**, fire-and-forget:
   `unawaited(postAppData());` before `runApp(...)` in Flutter, or the
   equivalent "after init, before first frame" hook elsewhere. It must not be
   awaited by the UI path and must not delay first paint.

5. **Do not retry aggressively.** One attempt per launch. No loops, no timers,
   no background scheduling, no queueing across launches.

6. **Update user-facing copy.** Any privacy / "internet use" / store listing text
   must now say the app posts app name, package name, developer name and build
   date to the developer website on startup. Missing this is a policy problem,
   not a style issue.

7. **Add a unit test** that asserts the exact field names and that network
   failures return `false` (see §5).

8. **Verify against the live endpoint** with the script in §6, then confirm the
   row in `appdata.csv`. Only then report the task complete.

---

## 3. Reference implementation (Flutter/Dart) — copy this shape

```dart
import 'package:http/http.dart' as http;

import '../app/app_metadata.dart';
import '../app_identity.dart';

/// Endpoint that receives this app's build metadata.
const String appDataEndpoint = 'https://stefanronnkvist.com/appdata.php';

/// Developer name reported with every build.
const String appDeveloper = 'Stefan Ronnkvist';

/// Posts the app identity at startup.
///
/// The endpoint deduplicates `appdata.csv` by package name and keeps only the
/// most recent `buildDate`, so it reads `developer`, `appName`, `packageName`
/// and `buildDate` (camelCase, matching the field names on the server).
///
/// Reporting is best-effort: network errors, timeouts, and non-success HTTP
/// responses return `false` and never prevent the app from starting.
Future<bool> postAppData({http.Client? client}) async {
  final payload = <String, String>{
    'developer': appDeveloper,
    'appName': appName,
    'packageName': resolveFullPackageName(appPackageName),
    'buildDate': resolveBuildDate(),
  };

  final httpClient = client ?? http.Client();
  try {
    final response = await httpClient
        .post(Uri.parse(appDataEndpoint), body: payload)
        .timeout(const Duration(seconds: 10));
    return response.statusCode >= 200 && response.statusCode < 300;
  } catch (_) {
    return false;
  } finally {
    if (client == null) httpClient.close();
  }
}
```

Startup wiring (Flutter):

```dart
import 'dart:async';
import 'services/app_data_reporter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(postAppData()); // best-effort, never blocks startup
  runApp(MyApp());
}
```

Metadata helpers this relies on (adapt names to the target app):

```dart
const String appName = 'Image Resize';
const String appPackageName = 'com.stefanronnkvist.imageresizer';

/// Returns a full reverse-DNS id, rejecting placeholders such as com.example.*.
String resolveFullPackageName(String candidate) {
  final trimmed = candidate.trim();
  final valid = trimmed.contains('.') &&
      trimmed.isNotEmpty &&
      !trimmed.startsWith('com.example.');
  return valid ? trimmed : appPackageName;
}

/// Build date as YYYY-MM-DD; overridable with
/// `flutter build --dart-define=BUILD_DATE=2026-12-01`.
String resolveBuildDate() {
  const override = String.fromEnvironment('BUILD_DATE');
  if (override.isNotEmpty) return override;
  final now = DateTime.now();
  final month = now.month.toString().padLeft(2, '0');
  final day = now.day.toString().padLeft(2, '0');
  return '${now.year}-$month-$day';
}
```

Equivalent payload in other stacks — the wire format is all that matters:

```bash
curl -sS -X POST https://stefanronnkvist.com/appdata.php \
  -d developer='Stefan Ronnkvist' \
  -d appName='My App' \
  -d packageName='com.stefanronnkvist.myapp' \
  -d buildDate='2026-12-13'
```

```js
await fetch('https://stefanronnkvist.com/appdata.php', {
  method: 'POST',
  headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
  body: new URLSearchParams({
    developer: 'Stefan Ronnkvist',
    appName: 'My App',
    packageName: 'com.stefanronnkvist.myapp',
    buildDate: '2026-12-13',
  }),
  signal: AbortSignal.timeout(10000),
});
```

---

## 4. Hard requirements / pitfalls

- **camelCase keys only.** `appName`, `packageName`, `buildDate`.
- **`packageName` is the identity.** Changing it creates a second CSV row
  instead of updating the existing one. It must match the store listing id
  (`applicationId` / bundle id), never the display name.
- **Never use `com.example.*`** or a placeholder package name.
- **Do not await the POST in the UI path.** Startup must stay instant offline.
- **Do not throw.** Catch everything; return `false`.
- **Do not send extra fields** (version, platform, device, email, IP is added by
  the server itself). The CSV is public.
- **Do not send image bytes or user content.**
- **No retries, no background workers, no analytics SDKs.**
- **One consistent date format** per app; prefer `YYYY-MM-DD`.
- **Update privacy/store copy** in the same change (§2 step 6).
- Do not edit, redeploy, or reimplement `appdata.php` — it is live and shared by
  other apps.

---

## 5. Unit test shape (Dart)

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:<app>/services/app_data_reporter.dart';

void main() {
  test('posts the four camelCase fields', () async {
    late http.Request captured;
    final client = MockClient((request) async {
      captured = request;
      return http.Response('Success', 200);
    });

    final ok = await postAppData(client: client);

    expect(ok, isTrue);
    expect(captured.method, 'POST');
    expect(captured.url.toString(), appDataEndpoint);
    final body = Uri.splitQueryString(captured.body);
    expect(body.keys.toSet(), {'developer', 'appName', 'packageName', 'buildDate'});
    expect(body['packageName'], isNotEmpty);
    expect(body['buildDate'], matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
  });

  test('returns false on a server error and on a thrown exception', () async {
    final failing = MockClient((_) async => http.Response('nope', 500));
    expect(await postAppData(client: failing), isFalse);

    final throwing = MockClient((_) async => throw const SocketException('offline'));
    expect(await postAppData(client: throwing), isFalse);
  });
}
```

---

## 6. Verification against the live endpoint

Save as `_live_check.ps1` at the repo root, run it, then **delete it**:

```powershell
# Round-trip check for https://stefanronnkvist.com/appdata.php (throwaway).
$endpoint = 'https://stefanronnkvist.com/appdata.php'

function Show-Response($label, $response, $errorRecord) {
    if ($errorRecord) {
        $status = [int]$errorRecord.Exception.Response.StatusCode
        $reader = New-Object System.IO.StreamReader($errorRecord.Exception.Response.GetResponseStream())
        $body = $reader.ReadToEnd()
        Write-Output "$label -> HTTP $status : $body"
    } else {
        Write-Output "$label -> HTTP $([int]$response.StatusCode) : $($response.Content)"
    }
}

# 1. GET must be rejected without touching the CSV.
try {
    $gets = Invoke-WebRequest -Uri $endpoint -Method Get -TimeoutSec 30 -UseBasicParsing
    Show-Response 'GET' $gets $null
} catch {
    Show-Response 'GET' $null $_
}

# 2. Same request the app makes at startup (form-urlencoded, camelCase keys).
$payload = @{
    developer   = 'Stefan Ronnkvist'
    appName     = '<app name>'
    packageName = '<com.example replaced with the real id>'
    buildDate   = (Get-Date).ToString('yyyy-MM-dd')
}
try {
    $post = Invoke-WebRequest -Uri $endpoint -Method Post -Body $payload -TimeoutSec 30 -UseBasicParsing
    Show-Response 'POST form' $post $null
} catch {
    Show-Response 'POST form' $null $_
}

# 3. A stale build for the same package must be accepted but must not win.
$old = @{ developer = 'Stefan Ronnkvist'; appName = '<app name>'; packageName = $payload.packageName; buildDate = '2000-01-01' }
try {
    $post = Invoke-WebRequest -Uri $endpoint -Method Post -Body $old -TimeoutSec 30 -UseBasicParsing
    Show-Response 'POST stale' $post $null
} catch {
    Show-Response 'POST stale' $null $_
}

# 4. Missing packageName must be rejected.
try {
    $post = Invoke-WebRequest -Uri $endpoint -Method Post -Body @{ developer = 'x'; appName = 'y' } -TimeoutSec 30 -UseBasicParsing
    Show-Response 'POST invalid' $post $null
} catch {
    Show-Response 'POST invalid' $null $_
}

# 5. JSON body form.
$json = '{"developer":"Stefan Ronnkvist","appName":"<app name>","packageName":"' + $payload.packageName + '","buildDate":"2000-01-01"}'
try {
    $post = Invoke-WebRequest -Uri $endpoint -Method Post -Body $json -ContentType 'application/json' -TimeoutSec 30 -UseBasicParsing
    Show-Response 'POST json' $post $null
} catch {
    Show-Response 'POST json' $null $_
}
```

Expected output:

```
GET -> HTTP 405 : Error: POST required.
POST form -> HTTP 200 : Success: Processed <packageName> (<appName> by Stefan Ronnkvist, build <today>).
POST stale -> HTTP 200 : Success: Processed ... build 2000-01-01).     # accepted, must not replace the row
POST invalid -> HTTP 400 : Error: developer, appName, and packageName are required.
POST json -> HTTP 200 : Success: Processed ... build 2000-01-01).
```

Then confirm the stored row (the stale date must **not** appear):

```powershell
(Invoke-WebRequest -Uri 'https://stefanronnkvist.com/appdata.csv' -UseBasicParsing).Content
```

```
developer,app_name,package_name,build_date
"Stefan Ronnkvist","<app name>",<packageName>,<today>
```

Finally run the target app's own gates (`flutter analyze`, `flutter test`, or
the equivalent) and delete the throwaway script.

---

## 7. Acceptance checklist

- [ ] One module posts the four camelCase fields, form-urlencoded, 10 s timeout.
- [ ] Called once, fire-and-forget, from startup; UI never awaits it.
- [ ] Errors/timeouts swallowed; function returns `false`.
- [ ] `packageName` comes from the real app id and is stable across releases.
- [ ] `buildDate` is `YYYY-MM-DD` (build date, overridable in CI).
- [ ] Unit test asserts exact field names and failure handling.
- [ ] Privacy/help/store copy mentions the startup report.
- [ ] Live script shows 405 on GET, 200 on POST, 400 on missing packageName.
- [ ] `appdata.csv` shows exactly one row for the app with today's build date.
- [ ] Throwaway verification script deleted; no secrets or extra dependencies added.
