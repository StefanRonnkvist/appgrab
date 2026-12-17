class AppGrabConfig {
  const AppGrabConfig({
    required this.baseFolder,
    required this.destinationFolder,
    required this.windowsOutput,
    required this.apkOutput,
    required this.aabOutput,
    required this.webOutput,
    required this.vscodeOutput,
    this.projectFilter = '',
  });

  final String baseFolder;
  final String destinationFolder;
  final String windowsOutput;
  final String apkOutput;
  final String aabOutput;
  final String webOutput;
  final String vscodeOutput;

  /// Optional space/comma separated filter applied to project folder names
  /// when collecting files. Empty means all folders are included.
  final String projectFilter;

  static const String defaultWindowsOutput =
      r'\build\windows\x64\runner\Release';
  static const String defaultApkOutput =
      r'\build\app\outputs\apk\release\app-release.apk';
  static const String defaultAabOutput =
      r'\build\app\outputs\bundle\release\app-release.aab';
  static const String defaultWebOutput = r'\build\web';
  static const String defaultVscodeOutput = r'\.vscode';

  static const AppGrabConfig defaults = AppGrabConfig(
    baseFolder: r'G:\My Drive',
    destinationFolder: r'G:\My Drive',
    windowsOutput: defaultWindowsOutput,
    apkOutput: defaultApkOutput,
    aabOutput: defaultAabOutput,
    webOutput: defaultWebOutput,
    vscodeOutput: defaultVscodeOutput,
  );

  AppGrabConfig copyWith({
    String? baseFolder,
    String? destinationFolder,
    String? windowsOutput,
    String? apkOutput,
    String? aabOutput,
    String? webOutput,
    String? vscodeOutput,
    String? projectFilter,
  }) {
    return AppGrabConfig(
      baseFolder: baseFolder ?? this.baseFolder,
      destinationFolder: destinationFolder ?? this.destinationFolder,
      windowsOutput: windowsOutput ?? this.windowsOutput,
      apkOutput: apkOutput ?? this.apkOutput,
      aabOutput: aabOutput ?? this.aabOutput,
      webOutput: webOutput ?? this.webOutput,
      vscodeOutput: vscodeOutput ?? this.vscodeOutput,
      projectFilter: projectFilter ?? this.projectFilter,
    );
  }

  Map<String, String> toPreferencesMap() {
    return <String, String>{
      'baseFolder': baseFolder,
      'destinationFolder': destinationFolder,
      'windowsOutput': windowsOutput,
      'apkOutput': apkOutput,
      'aabOutput': aabOutput,
      'webOutput': webOutput,
      'vscodeOutput': vscodeOutput,
      'projectFilter': projectFilter,
    };
  }

  factory AppGrabConfig.fromPreferencesMap(Map<String, String> values) {
    String read(String key, String fallback) {
      final value = values[key];
      if (value == null || value.trim().isEmpty) {
        return fallback;
      }
      return value;
    }

    return AppGrabConfig(
      baseFolder: read('baseFolder', defaults.baseFolder),
      destinationFolder: read('destinationFolder', defaults.destinationFolder),
      windowsOutput: read('windowsOutput', defaultWindowsOutput),
      apkOutput: read('apkOutput', defaultApkOutput),
      aabOutput: read('aabOutput', defaultAabOutput),
      webOutput: read('webOutput', defaultWebOutput),
      vscodeOutput: read('vscodeOutput', defaultVscodeOutput),
      projectFilter: values['projectFilter']?.trim() ?? '',
    );
  }
}

/// Returns the filter terms from [filter], or an empty list when unset.
List<String> projectFilterTerms(String filter) {
  final normalized = filter.trim().toLowerCase();
  if (normalized.isEmpty) {
    return const <String>[];
  }
  return normalized
      .split(RegExp(r'[\s,]+'))
      .where((term) => term.isNotEmpty)
      .toList(growable: false);
}

/// True when [folderName] matches [filter] (empty filter matches everything).
bool matchesProjectFilter(String folderName, String filter) {
  final terms = projectFilterTerms(filter);
  if (terms.isEmpty) {
    return true;
  }
  final name = folderName.toLowerCase();
  return terms.any(name.contains);
}

/// Filters project folder names by [filter], preserving their order.
List<String> applyProjectFilter(List<String> folders, String filter) {
  if (projectFilterTerms(filter).isEmpty) {
    return folders;
  }
  return folders
      .where((folder) => matchesProjectFilter(folder, filter))
      .toList(growable: false);
}
