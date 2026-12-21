import 'package:http/http.dart' as http;

/// Endpoint that receives this app's build metadata.
/// This is the same appdata reporter used by Image Resize.
const String appDataEndpoint = 'https://stefanronnkvist.com/appdata.php';

/// Public CSV where the server stores the latest row per package name.
const String appDataCsvUrl = 'https://stefanronnkvist.com/appdata.csv';

/// Developer name reported with every build.
const String appDeveloper = 'Stefan Ronnkvist';

/// App identity reported to the appdata endpoint.
const String appName = 'App Grab';

/// Full reverse-DNS package id. Keep stable across releases: this is the
/// dedupe key used by appdata.csv.
const String appPackageName = 'com.stefanronnkvist.free.appgrab';

/// Number of days since the epoch used when BUILD_DATE is not supplied.
String resolveBuildDate() {
  const override = String.fromEnvironment('BUILD_DATE');
  if (override.isNotEmpty) {
    return override;
  }
  final now = DateTime.now();
  final month = now.month.toString().padLeft(2, '0');
  final day = now.day.toString().padLeft(2, '0');
  return '${now.year}-$month-$day';
}

/// Returns the full reverse-DNS package id, rejecting placeholders.
String resolveFullPackageName(String candidate) {
  final trimmed = candidate.trim();
  final valid =
      trimmed.contains('.') &&
      trimmed.isNotEmpty &&
      !trimmed.startsWith('com.example.');
  return valid ? trimmed : appPackageName;
}

/// The four camelCase fields the appdata endpoint accepts.
///
/// The CSV is public and the server ignores any other key, so this is the
/// complete payload: developer, app name, package name, and build date.
Map<String, String> appDataPayload({
  String developer = appDeveloper,
  String name = appName,
  String packageName = appPackageName,
  String? buildDate,
}) {
  return <String, String>{
    'developer': developer,
    'appName': name,
    'packageName': resolveFullPackageName(packageName),
    'buildDate': buildDate ?? resolveBuildDate(),
  };
}

/// Posts this app's identity/build metadata to the appdata endpoint.
///
/// Must not block startup and must never throw. Returns true only for a 2xx
/// response; timeouts, network errors, and non-2xx responses return false.
Future<bool> postAppData({http.Client? client}) async {
  return (await uploadAppData(client: client)).ok;
}

/// Result of an explicit [uploadAppData] call, including what the server said
/// so the Information tab can show the outcome.
class AppDataUploadResult {
  const AppDataUploadResult({
    required this.ok,
    required this.statusCode,
    this.message = '',
  });

  /// True only for a 2xx response.
  final bool ok;

  /// HTTP status, or 0 when the request did not complete.
  final int statusCode;

  /// The plain-text server response (or the transport error).
  final String message;
}

/// Uploads the current app data to [appDataEndpoint]: developer, app name,
/// package name, and build date, form-urlencoded, with a 10 s timeout.
///
/// The endpoint writes [appDataCsvUrl] on the server; clients do not POST to
/// the .csv file itself. This never throws; network errors return `ok: false`.
Future<AppDataUploadResult> uploadAppData({http.Client? client}) async {
  final httpClient = client ?? http.Client();
  try {
    final response = await httpClient
        .post(Uri.parse(appDataEndpoint), body: appDataPayload())
        .timeout(const Duration(seconds: 10));
    return AppDataUploadResult(
      ok: response.statusCode >= 200 && response.statusCode < 300,
      statusCode: response.statusCode,
      message: response.body.trim(),
    );
  } catch (error) {
    return AppDataUploadResult(ok: false, statusCode: 0, message: '$error');
  } finally {
    if (client == null) {
      httpClient.close();
    }
  }
}

/// Fetches the public appdata CSV to confirm this app's stored row.
Future<String> fetchAppDataCsv({http.Client? client}) async {
  final httpClient = client ?? http.Client();
  try {
    final response = await httpClient
        .get(Uri.parse(appDataCsvUrl))
        .timeout(const Duration(seconds: 10));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw FormatException('Server returned status ${response.statusCode}.');
    }
    return response.body;
  } finally {
    if (client == null) {
      httpClient.close();
    }
  }
}
