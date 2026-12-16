import 'package:http/http.dart' as http;

/// Endpoint that receives this app's build metadata.
/// This is the same appdata reporter used by Image Resize.
const String appDataEndpoint = 'https://stefanronnkvist.com/appdata.php';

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

/// Posts this app's identity/build metadata to the appdata endpoint.
///
/// Must not block startup and must never throw. Returns true only for a 2xx
/// response; timeouts, network errors, and non-2xx responses return false.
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
    if (client == null) {
      httpClient.close();
    }
  }
}
