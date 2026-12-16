import 'package:path/path.dart' as p;

import '../app_grab_config.dart';
import '../storage/directory_storage.dart';

class ProcessResult {
  const ProcessResult({required this.message, this.error = false});

  final String message;
  final bool error;

  ProcessResult copyWith({String? message, bool? error}) {
    return ProcessResult(
      message: message ?? this.message,
      error: error ?? this.error,
    );
  }
}

class ProcessService {
  ProcessService(this.storage, this.onProgress);

  final DirectoryStorage storage;
  final void Function(String) onProgress;

  static const List<String> _windowsExtensions = <String>[
    '.exe',
    '.msix',
    '.dll',
  ];

  Future<String> createProjectFolders(AppGrabConfig config) async {
    final projects = await _selectedProjectNames(config);
    if (projects.isEmpty) {
      return 'No selected folders to create.';
    }
    var count = 0;
    for (final project in projects) {
      final destination = p.join(config.destinationFolder, project);
      await storage.createDirectory(destination);
      count++;
      onProgress('Created $destination');
    }
    return 'Created $count project folder(s).';
  }

  Future<String> copyStoreListing(
    AppGrabConfig config,
    List<String> selected,
  ) async {
    final projects = selected;
    if (projects.isEmpty) {
      return 'No selected folders to process.';
    }
    var copied = 0;
    for (final project in projects) {
      final source = p.join(config.baseFolder, project, 'store_listing');
      final files = await storage.listFilesRecursive(source);
      for (final relative in files) {
        final target = p.join(
          config.destinationFolder,
          project,
          'store_listing',
          relative,
        );
        await storage.copyFile(p.join(source, relative), target);
        copied++;
        onProgress('Copied $relative');
      }
    }
    if (copied == 0) {
      return 'No store_listing files found in the selected folders.';
    }
    return 'Copied $copied store listing file(s) to destination folder(s).';
  }

  Future<String> copyJsonFiles(
    AppGrabConfig config,
    List<String> selected,
  ) async {
    final projects = selected;
    if (projects.isEmpty) {
      return 'No selected folders to process.';
    }
    final relativeVscode = normalizeRelativePath(
      config.vscodeOutput,
      fallback: AppGrabConfig.defaultVscodeOutput,
    );
    var copied = 0;
    for (final project in projects) {
      final source = p.join(config.baseFolder, project, relativeVscode);
      final files = await storage.listFilesRecursive(source);
      for (final relative in files) {
        if (!hasExtension(relative, '.json')) {
          continue;
        }
        final target = p.join(
          config.destinationFolder,
          project,
          relativeVscode,
          relative,
        );
        await storage.copyFile(p.join(source, relative), target);
        copied++;
        onProgress('Copied $relative');
      }
    }
    if (copied == 0) {
      return 'No .json files found in .vscode folder.';
    }
    return 'Copied $copied JSON file(s) from .vscode to destination folder(s).';
  }

  Future<String> copyWindows(AppGrabConfig config) async {
    final projects = await _selectedProjectNames(config);
    if (projects.isEmpty) {
      return 'No selected folders to process.';
    }
    final relativeOutput = normalizeRelativePath(
      config.windowsOutput,
      fallback: AppGrabConfig.defaultWindowsOutput,
    );
    var copied = 0;
    for (final project in projects) {
      final sourceRoot = p.join(config.baseFolder, project, relativeOutput);
      final sourceDir = p.dirname(sourceRoot);
      if (!await storage.exists(sourceDir)) {
        continue;
      }
      final files = await storage.listFilesRecursive(sourceDir);
      for (final relative in files) {
        if (!_windowsExtensions.any((ext) => hasExtension(relative, ext))) {
          continue;
        }
        final source = p.join(sourceDir, relative);
        final target = p.join(
          config.destinationFolder,
          project,
          p.basename(relative),
        );
        await storage.copyFile(source, target);
        copied++;
        onProgress('Copied ${p.basename(relative)}');
      }
    }
    if (copied == 0) {
      return 'No .exe or .msix files found.';
    }
    return 'Copied $copied Windows file(s) to destination folder(s).';
  }

  Future<String> copyApk(AppGrabConfig config) async {
    final projects = await _selectedProjectNames(config);
    if (projects.isEmpty) {
      return 'No selected folders to process.';
    }
    final relativeOutput = normalizeRelativePath(
      config.apkOutput,
      fallback: AppGrabConfig.defaultApkOutput,
    );
    var copied = 0;
    for (final project in projects) {
      final sourcePath = p.join(config.baseFolder, project, relativeOutput);
      final sourceDir = p.dirname(sourcePath);
      if (!await storage.exists(sourceDir)) {
        continue;
      }
      final files = await storage.listFilesRecursive(sourceDir);
      for (final relative in files) {
        if (!hasExtension(relative, '.apk')) {
          continue;
        }
        final target = p.join(
          config.destinationFolder,
          project,
          p.basename(relative),
        );
        await storage.copyFile(p.join(sourceDir, relative), target);
        copied++;
        onProgress('Copied ${p.basename(relative)}');
      }
    }
    if (copied == 0) {
      return 'No .apk files found.';
    }
    return 'Copied $copied APK file(s) to destination folder(s).';
  }

  Future<String> copyAab(AppGrabConfig config) async {
    final projects = await _selectedProjectNames(config);
    if (projects.isEmpty) {
      return 'No selected folders to process.';
    }
    final relativeOutput = normalizeRelativePath(
      config.aabOutput,
      fallback: AppGrabConfig.defaultAabOutput,
    );
    var copied = 0;
    for (final project in projects) {
      final sourcePath = p.join(config.baseFolder, project, relativeOutput);
      final sourceDir = p.dirname(sourcePath);
      if (!await storage.exists(sourceDir)) {
        continue;
      }
      final files = await storage.listFilesRecursive(sourceDir);
      for (final relative in files) {
        if (!hasExtension(relative, '.aab')) {
          continue;
        }
        final target = p.join(
          config.destinationFolder,
          project,
          p.basename(relative),
        );
        await storage.copyFile(p.join(sourceDir, relative), target);
        copied++;
        onProgress('Copied ${p.basename(relative)}');
      }
    }
    if (copied == 0) {
      return 'No .aab files found.';
    }
    return 'Copied $copied AAB file(s) to destination folder(s).';
  }

  Future<String> copyWeb(AppGrabConfig config) async {
    final projects = await _selectedProjectNames(config);
    if (projects.isEmpty) {
      return 'No selected folders to process.';
    }
    final relativeOutput = normalizeRelativePath(
      config.webOutput,
      fallback: AppGrabConfig.defaultWebOutput,
    );
    var copied = 0;
    for (final project in projects) {
      final source = p.join(config.baseFolder, project, relativeOutput);
      final files = await storage.listFilesRecursive(source);
      for (final relative in files) {
        final target = p.join(
          config.destinationFolder,
          project,
          p.join('web', relative),
        );
        await storage.copyFile(p.join(source, relative), target);
        copied++;
        onProgress('Copied $relative');
      }
    }
    if (copied == 0) {
      return 'No web files found.';
    }
    return 'Copied $copied web file(s) to destination folder(s).';
  }

  Future<String> copyScriptsAndTool(AppGrabConfig config) async {
    final projects = await _selectedProjectNames(config);
    if (projects.isEmpty) {
      return 'No selected folders to process.';
    }
    var copied = 0;
    for (final project in projects) {
      for (final folder in <String>['scripts', 'tool']) {
        final source = p.join(config.baseFolder, project, folder);
        final files = await storage.listDirectFiles(source);
        for (final name in files) {
          if (!hasExtension(name, '.ps1') && !hasExtension(name, '.json')) {
            continue;
          }
          final target = p.join(
            config.destinationFolder,
            project,
            folder,
            name,
          );
          await storage.copyFile(p.join(source, name), target);
          copied++;
          onProgress('Copied $name');
        }
      }
    }
    if (copied == 0) {
      return 'No .ps1 or .json files found in the scripts or tool folders.';
    }
    return 'Copied $copied script or tool file(s) to destination folder(s).';
  }

  Future<String> copyPlayStoreIconsToWeb(AppGrabConfig config) async {
    final projects = await _selectedProjectNames(config);
    if (projects.isEmpty) {
      return 'No matching Play Store icons and web folders found.';
    }
    var copied = 0;
    for (final project in projects) {
      final iconCandidates = await _findIconCandidates(config.baseFolder);
      for (final iconPath in iconCandidates) {
        final sourceProject = _projectNameFromIconFolder(iconPath);
        final webDir = p.join(
          config.baseFolder,
          sourceProject,
          normalizeRelativePath(
            config.webOutput,
            fallback: AppGrabConfig.defaultWebOutput,
          ),
        );
        if (!await storage.exists(webDir)) {
          continue;
        }
        final files = await storage.listFilesRecursive(webDir);
        for (final relative in files) {
          if (!hasExtension(relative, '.png') &&
              !hasExtension(relative, '.ico') &&
              !hasExtension(relative, '.jpg')) {
            continue;
          }
          final target = p.join(
            config.destinationFolder,
            project,
            'web',
            p.basename(relative),
          );
          await storage.copyFile(p.join(webDir, relative), target);
          copied++;
        }
      }
    }
    if (copied == 0) {
      return 'No matching Play Store icons and web folders found.';
    }
    return 'Copied $copied Play Store icon(s) to web folder(s).';
  }

  Future<String> cleanFolders(AppGrabConfig config) async {
    if (!await storage.exists(config.destinationFolder)) {
      return 'Destination folder does not exist.';
    }
    final subfolders = await storage.listAllSubfolders(
      config.destinationFolder,
    );
    var removed = 0;
    for (final relative in _deepestFirst(subfolders)) {
      final path = p.join(config.destinationFolder, relative);
      final files = await storage.listFilesRecursive(path);
      final nestedFolders = await storage.listAllSubfolders(path);
      if (files.isEmpty && nestedFolders.isEmpty) {
        final marker = await _markerFile(path);
        if (marker != null) {
          final removedMarker = await storage.deleteFileIfEmpty(marker);
          if (!removedMarker) {
            continue;
          }
        }
        await storage.deleteFileIfEmpty(path);
        removed++;
        onProgress('Removed $path');
      }
    }
    if (removed == 0) {
      return 'No empty folders found to remove.';
    }
    return 'Removed $removed empty folder(s).';
  }

  Future<List<String>> _selectedProjectNames(AppGrabConfig config) async {
    return storage.listImmediateSubfolders(config.baseFolder);
  }

  Future<List<String>> _findIconCandidates(String baseFolder) async {
    final folders = await storage.listAllSubfolders(baseFolder);
    final matches = <String>[];
    for (final relative in folders) {
      final name = p.basename(relative).toLowerCase();
      if (name.contains('-icons') || name.contains('-incons')) {
        matches.add(p.join(baseFolder, relative));
      }
    }
    return matches;
  }

  String _projectNameFromIconFolder(String iconFolder) {
    final name = p.basename(iconFolder);
    return name.replaceFirst(
      RegExp(r'-(icons|incons)$', caseSensitive: false),
      '',
    );
  }

  List<String> _deepestFirst(List<String> folders) {
    final sorted = List<String>.from(folders);
    sorted.sort((a, b) {
      final depth = _depth(b).compareTo(_depth(a));
      if (depth != 0) {
        return depth;
      }
      return b.toLowerCase().compareTo(a.toLowerCase());
    });
    return sorted;
  }

  int _depth(String path) {
    return path
        .split(RegExp(r'[\\/]+'))
        .where((segment) => segment.isNotEmpty)
        .length;
  }

  Future<String?> _markerFile(String directory) async {
    final files = await storage.listDirectFiles(directory);
    for (final name in files) {
      return p.join(directory, name);
    }
    return null;
  }
}
