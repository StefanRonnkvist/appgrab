/// Static metadata about the running app build.
///
/// The Privacy Policy dialog (lib/widgets/privacy_policy_tab.dart) reads
/// [appDeveloper], [appPackageName], [appVersion] and [resolveBuildDate] by
/// name. Keep [appVersion] in step with `pubspec.yaml` `version:` (x.y.z+n);
/// `scripts/bump-version.ps1` rewrites it on every bump.
library;

/// Programmer shown in the Privacy Policy tile.
const String appDeveloper = 'Stefan Ronnkvist';

/// Reverse-DNS package identifier (Android applicationId / iOS bundle id).
const String appPackageName = 'com.stefanronnkvist.free.appgrab';

/// Version as published (keep in sync with `pubspec.yaml` `version:` x.y.z+n;
/// maintained by `scripts/bump-version.ps1`).
const String appVersion = '0.1.63';

/// Date the binary was produced, YYYY-MM-DD.
///
/// Override in CI with `--dart-define=BUILD_DATE=2026-12-01`; when absent the
/// current date is used, which for normal local/CI builds is the build date.
String resolveBuildDate() {
  const override = String.fromEnvironment('BUILD_DATE');
  if (override.isNotEmpty) return override;
  final now = DateTime.now();
  final month = now.month.toString().padLeft(2, '0');
  final day = now.day.toString().padLeft(2, '0');
  return '${now.year}-$month-$day';
}
