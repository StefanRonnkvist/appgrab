import 'package:path/path.dart' as p;

import '../app_grab_config.dart';
import '../storage/directory_storage.dart';

/// Copies configured release outputs into `<destination>/<project>`.
class ProcessService {
  ProcessService(this.storage, this.onProgress);

  final DirectoryStorage storage;
  final void Function(String) onProgress;

  static const List<String> _windowsExtensions = <String>[
    '.exe',
    '.msix',
    '.dll',
  ];

  Future<String> createProjectFolders(
    AppGrabConfig config,
    List<String> projects,
  ) async {
    if (projects.isEmpty) {
      return 'No selected folders to create.';
    }
    for (final project in projects) {
      await storage.createDirectory(p.join(config.destinationFolder, project));
    }
    return 'Created ${projects.length} project folder(s).';
  }

  Future<String> copyWindows(AppGrabConfig config, List<String> projects) {
    return _copyFlattened(
      config,
      projects: projects,
      sourceRelative: config.windowsOutput,
      fallbackRelative: AppGrabConfig.defaultWindowsOutput,
      extensions: _windowsExtensions,
      emptyMessage: 'No .exe or .msix files found.',
      label: 'Windows',
    );
  }

  Future<String> copyApk(AppGrabConfig config, List<String> projects) {
    return _copyFlattened(
      config,
      projects: projects,
      sourceRelative: config.apkOutput,
      fallbackRelative: AppGrabConfig.defaultApkOutput,
      extensions: const <String>['.apk'],
      emptyMessage: 'No .apk files found.',
      label: 'APK',
    );
  }

  Future<String> copyAab(AppGrabConfig config, List<String> projects) {
    return _copyFlattened(
      config,
      projects: projects,
      sourceRelative: config.aabOutput,
      fallbackRelative: AppGrabConfig.defaultAabOutput,
      extensions: const <String>['.aab'],
      emptyMessage: 'No .aab files found.',
      label: 'AAB',
    );
  }

  /// Copies build/web into `<destination>/<project>/web`, keeping structure.
  Future<String> copyWeb(AppGrabConfig config, List<String> projects) async {
    if (projects.isEmpty) {
      return 'No selected folders to process.';
    }
    final sourceRelative = normalizeRelativePath(
      config.webOutput,
      fallback: AppGrabConfig.defaultWebOutput,
    );
    var copied = 0;
    for (final project in projects) {
      final sourceDir = p.join(config.baseFolder, project, sourceRelative);
      if (!await storage.exists(sourceDir)) {
        continue;
      }
      copied += await _copyTree(
        sourceDir: sourceDir,
        targetDir: p.join(config.destinationFolder, project, 'web'),
        accept: (_) => true,
      );
    }
    if (copied == 0) {
      return 'No web files found.';
    }
    return 'Copied $copied web file(s) to destination folder(s).';
  }

  /// Copies direct .ps1 files from scripts/tool and direct .json files from
  /// store_listing.
  Future<String> copyScriptsAndTool(
    AppGrabConfig config,
    List<String> projects,
  ) async {
    if (projects.isEmpty) {
      return 'No selected folders to process.';
    }
    final scriptsFolder = normalizeRelativePath(
      config.scriptsOutput,
      fallback: AppGrabConfig.defaultScriptsOutput,
    );
    final toolFolder = normalizeRelativePath(
      config.toolOutput,
      fallback: AppGrabConfig.defaultToolOutput,
    );
    final storeListingFolder = normalizeRelativePath(
      config.storeListingOutput,
      fallback: AppGrabConfig.defaultStoreListingOutput,
    );
    var copied = 0;
    for (final project in projects) {
      for (final folder in <String>[scriptsFolder, toolFolder]) {
        copied += await _copyDirectFiles(
          config,
          project,
          folder,
          folder,
          const <String>['.ps1'],
        );
      }
      copied += await _copyDirectFiles(
        config,
        project,
        storeListingFolder,
        storeListingFolder,
        const <String>['.json'],
      );
    }
    if (copied == 0) {
      return 'No .ps1 or .json files found in the scripts, tool, or '
          'store_listing folders.';
    }
    return 'Copied $copied script or tool file(s) to destination folder(s).';
  }

  /// Copies the store listing folder recursively, keeping structure.
  Future<String> copyStoreListing(
    AppGrabConfig config,
    List<String> projects,
  ) async {
    if (projects.isEmpty) {
      return 'No selected folders to process.';
    }
    final storeListingFolder = normalizeRelativePath(
      config.storeListingOutput,
      fallback: AppGrabConfig.defaultStoreListingOutput,
    );
    var copied = 0;
    for (final project in projects) {
      copied += await _copyTree(
        sourceDir: p.join(config.baseFolder, project, storeListingFolder),
        targetDir: p.join(
          config.destinationFolder,
          project,
          storeListingFolder,
        ),
        accept: (_) => true,
      );
    }
    if (copied == 0) {
      return 'No store listing files found in the selected folders.';
    }
    return 'Copied $copied store listing file(s) to destination folder(s).';
  }

  /// Copies matching files from the VS Code folder recursively.
  Future<String> copyJsonFiles(
    AppGrabConfig config,
    List<String> projects,
  ) async {
    if (projects.isEmpty) {
      return 'No selected folders to process.';
    }
    final adapter = normalizeRelativePath(
      config.vscodeOutput,
      fallback: AppGrabConfig.defaultVscodeOutput,
    );
    var copied = 0;
    for (final project in projects) {
      copied += await _copyTree(
        sourceDir: p.join(config.baseFolder, project, adapter),
        targetDir: p.join(config.destinationFolder, project, adapter),
        accept: (relative) => hasExtension(relative, '.json'),
      );
    }
    if (copied == 0) {
      return 'No .json files found in .vscode folder.';
    }
    return 'Copied $copied JSON file(s) from .vscode to destination folder(s).';
  }

  /// Scans the base folder for sibling icon folders (whose name ends with
  /// [AppGrabConfig.iconFolderSuffix]), then copies the icon configured by
  /// [AppGrabConfig.iconSource] into the matching project's web build and
  /// destination web folder.
  Future<String> copyPlayStoreIconsToWeb(
    AppGrabConfig config,
    List<String> projects,
  ) async {
    if (projects.isEmpty) {
      return 'No selected folders to process.';
    }
    final selected = projects.toSet();
    final suffix = config.iconFolderSuffix.trim().isEmpty
        ? AppGrabConfig.defaultIconFolderSuffix
        : config.iconFolderSuffix.trim();
    final iconSource = normalizeRelativePath(
      config.iconSource,
      fallback: AppGrabConfig.defaultIconSource,
    );
    final iconFileName = config.iconFileName.trim().isEmpty
        ? AppGrabConfig.defaultIconFileName
        : config.iconFileName.trim();
    final relativeWeb = p.join(
      normalizeRelativePath(
        config.webOutput,
        fallback: AppGrabConfig.defaultWebOutput,
      ),
      normalizeRelativePath(
        config.iconWebSource,
        fallback: AppGrabConfig.defaultIconWebSource,
      ),
    );
    final webTarget = normalizeRelativePath(
      config.iconWebTarget,
      fallback: AppGrabConfig.defaultIconWebTarget,
    );
    var copied = 0;
    for (final relative in await storage.listAllSubfolders(config.baseFolder)) {
      // Only immediate subfolders of the base folder can be icon folders; the
      // deeper `android` folder inside one does not qualify.
      if (relative.contains(RegExp(r'[\\/]'))) {
        continue;
      }
      final name = p.basename(relative);
      if (!name.endsWith(suffix)) {
        continue;
      }
      final iconPath = p.join(config.baseFolder, relative, iconSource);
      if (!await storage.exists(iconPath)) {
        continue;
      }
      final project = _projectNameFromIconFolder(name, suffix);
      if (!selected.contains(project)) {
        continue;
      }
      final webDir = p.join(config.baseFolder, project, relativeWeb);
      if (!await storage.exists(webDir)) {
        continue;
      }
      await storage.copyFile(iconPath, p.join(webDir, iconFileName));
      await storage.copyFile(
        iconPath,
        p.join(config.destinationFolder, project, webTarget, iconFileName),
      );
      copied++;
      onProgress('Copied $iconFileName to $project');
    }
    if (copied == 0) {
      return 'No matching Play Store icons and web folders found.';
    }
    return 'Copied $copied Play Store icon(s) to web folder(s).';
  }

  /// Removes empty subfolders inside the destination project folders of the
  /// selected projects (never the destination or unselected projects).
  Future<String> cleanFolders(
    AppGrabConfig config,
    List<String> projects,
  ) async {
    if (projects.isEmpty) {
      return 'No selected folders to process.';
    }
    if (!await storage.exists(config.destinationFolder)) {
      return 'Destination folder does not exist.';
    }
    var removed = 0;
    for (final project in projects) {
      final projectDir = p.join(config.destinationFolder, project);
      if (!await storage.exists(projectDir)) {
        continue;
      }
      // Remove deepest empty folders first, then re-check so a parent that
      // became empty after its children were removed is also cleaned up.
      while (true) {
        final subfolders = await storage.listAllSubfolders(projectDir);
        if (subfolders.isEmpty) {
          break;
        }
        subfolders.sort((a, b) => _depth(b).compareTo(_depth(a)));
        var removedThisPass = 0;
        for (final relative in subfolders) {
          final path = p.join(projectDir, relative);
          if (!await storage.exists(path)) {
            continue;
          }
          final files = await storage.listFilesRecursive(path);
          if (files.isNotEmpty) {
            continue;
          }
          if (await storage.listAllSubfolders(path) case final nested
              when nested.isNotEmpty) {
            continue;
          }
          await storage.deleteEmptyFolder(path);
          removed++;
          removedThisPass++;
          onProgress('Removed $path');
        }
        if (removedThisPass == 0) {
          break;
        }
      }
      // Remove the project folder itself when nothing was copied into it.
      if (await storage.listFilesRecursive(projectDir) case final files
          when files.isEmpty) {
        if (await storage.listAllSubfolders(projectDir) case final nested
            when nested.isEmpty) {
          await storage.deleteEmptyFolder(projectDir);
          removed++;
          onProgress('Removed $projectDir');
        }
      }
    }
    if (removed == 0) {
      return 'No empty folders found to remove.';
    }
    return 'Removed $removed empty folder(s).';
  }

  Future<String> _copyFlattened(
    AppGrabConfig config, {
    required List<String> projects,
    required String sourceRelative,
    required String fallbackRelative,
    required List<String> extensions,
    required String emptyMessage,
    required String label,
  }) async {
    if (projects.isEmpty) {
      return 'No selected folders to process.';
    }
    final relative = normalizeRelativePath(
      sourceRelative,
      fallback: fallbackRelative,
    );
    final found = <(String, String, String)>[];
    for (final project in projects) {
      final sourceDir = await _resolveSourceFolder(
        p.join(config.baseFolder, project, relative),
      );
      if (sourceDir == null) {
        continue;
      }
      for (final file in await storage.listFilesRecursive(sourceDir)) {
        if (extensions.any((ext) => hasExtension(file, ext))) {
          found.add((project, sourceDir, file));
        }
      }
    }
    if (found.isEmpty) {
      return emptyMessage;
    }
    for (final (project, sourceDir, file) in found) {
      final name = p.basename(file);
      await storage.copyFile(
        p.join(sourceDir, file),
        p.join(config.destinationFolder, project, name),
      );
      onProgress('Copied $name');
    }
    return 'Copied ${found.length} $label file(s) to destination folder(s).';
  }

  /// Resolves where a flattened output should be read from.
  ///
  /// The configured path may be a folder (Windows output: `.../Release`) or a
  /// file (APK/AAB: `.../app-release.apk`). When the path itself is a folder it
  /// is searched recursively; when it is a file (or missing) its parent folder
  /// is searched instead. Returns `null` when neither exists.
  Future<String?> _resolveSourceFolder(String path) async {
    final normalized = p.normalize(path);
    if (await storage.exists(normalized)) {
      // The Windows output path is a folder, but in this case there are no
      // folders to enumerate; its parent still holds the release files.
      if (p.extension(normalized).isEmpty) {
        final files = await storage.listFilesRecursive(normalized);
        if (files.isNotEmpty) {
          return normalized;
        }
        final parent = p.dirname(normalized);
        return await storage.exists(parent) ? parent : null;
      }
      final parent = p.dirname(normalized);
      return await storage.exists(parent) ? parent : null;
    }
    final parent = p.dirname(normalized);
    if (parent == normalized) {
      return null;
    }
    return await storage.exists(parent) ? parent : null;
  }

  Future<int> _copyTree({
    required String sourceDir,
    required String targetDir,
    required bool Function(String relative) accept,
  }) async {
    var copied = 0;
    for (final relative in await storage.listFilesRecursive(sourceDir)) {
      if (!accept(relative)) {
        continue;
      }
      await storage.copyFile(
        p.join(sourceDir, relative),
        p.join(targetDir, relative),
      );
      copied++;
      onProgress('Copied $relative');
    }
    return copied;
  }

  Future<int> _copyDirectFiles(
    AppGrabConfig config,
    String project,
    String sourceFolder,
    String targetFolder,
    List<String> extensions,
  ) async {
    final source = p.join(config.baseFolder, project, sourceFolder);
    var copied = 0;
    for (final name in await storage.listDirectFiles(source)) {
      if (!extensions.any((ext) => hasExtension(name, ext))) {
        continue;
      }
      await storage.copyFile(
        p.join(source, name),
        p.join(config.destinationFolder, project, targetFolder, name),
      );
      copied++;
      onProgress('Copied $name');
    }
    return copied;
  }

  String _projectNameFromIconFolder(String name, String suffix) {
    final index = name.length - suffix.length;
    if (index <= 0) {
      return name;
    }
    return name.substring(0, index);
  }

  int _depth(String path) {
    return path
        .split(RegExp(r'[\\/]+'))
        .where((segment) => segment.isNotEmpty)
        .length;
  }
}
