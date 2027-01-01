class AppGrabConfig {
  const AppGrabConfig({
    required this.baseFolder,
    required this.destinationFolder,
    this.windowsOutput = defaultWindowsOutput,
    this.apkOutput = defaultApkOutput,
    this.aabOutput = defaultAabOutput,
    this.webOutput = defaultWebOutput,
    this.vscodeOutput = defaultVscodeOutput,
    this.scriptsOutput = defaultScriptsOutput,
    this.toolOutput = defaultToolOutput,
    this.storeListingOutput = defaultStoreListingOutput,
    this.projectFilter = '',
  });

  final String baseFolder;
  final String destinationFolder;
  final String windowsOutput;
  final String apkOutput;
  final String aabOutput;
  final String webOutput;
  final String vscodeOutput;

  /// Project-relative source folder for direct `.ps1` files.
  final String scriptsOutput;

  /// Project-relative source folder for direct `.ps1` files.
  final String toolOutput;

  /// Project-relative source folder for the store listing copy step.
  final String storeListingOutput;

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
  static const String defaultScriptsOutput = r'\scripts';
  static const String defaultToolOutput = r'\tool';
  static const String defaultStoreListingOutput = r'\store_listing';

  static const AppGrabConfig defaults = AppGrabConfig(
    baseFolder: r'G:\My Drive',
    destinationFolder: r'G:\My Drive',
  );

  AppGrabConfig copyWith({
    String? baseFolder,
    String? destinationFolder,
    String? windowsOutput,
    String? apkOutput,
    String? aabOutput,
    String? webOutput,
    String? vscodeOutput,
    String? scriptsOutput,
    String? toolOutput,
    String? storeListingOutput,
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
      scriptsOutput: scriptsOutput ?? this.scriptsOutput,
      toolOutput: toolOutput ?? this.toolOutput,
      storeListingOutput: storeListingOutput ?? this.storeListingOutput,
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
      'scriptsOutput': scriptsOutput,
      'toolOutput': toolOutput,
      'storeListingOutput': storeListingOutput,
      'projectFilter': projectFilter,
    };
  }

  factory AppGrabConfig.fromPreferencesMap(Map<String, String> values) {
    String read(String key, String fallback) {
      final value = values[key];
      if (value == null || value.trim().isEmpty) {
        return fallback;
      }
      return value.trim();
    }

    return AppGrabConfig(
      baseFolder: read('baseFolder', defaults.baseFolder),
      destinationFolder: read('destinationFolder', defaults.destinationFolder),
      windowsOutput: read('windowsOutput', defaultWindowsOutput),
      apkOutput: read('apkOutput', defaultApkOutput),
      aabOutput: read('aabOutput', defaultAabOutput),
      webOutput: read('webOutput', defaultWebOutput),
      vscodeOutput: read('vscodeOutput', defaultVscodeOutput),
      scriptsOutput: read('scriptsOutput', defaultScriptsOutput),
      toolOutput: read('toolOutput', defaultToolOutput),
      storeListingOutput: read('storeListingOutput', defaultStoreListingOutput),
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


