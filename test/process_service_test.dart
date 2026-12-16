import 'package:flutter_test/flutter_test.dart';

import 'package:appgrab/app_grab_config.dart';
import 'package:appgrab/process/process_service.dart';
import 'package:appgrab/storage/directory_storage.dart';

/// In-memory storage that keeps a simple set of files and folders.
class _MemoryStorage implements DirectoryStorage {
  final Map<String, String> files = <String, String>{};
  final Set<String> folders = <String>{};

  String _n(String path) {
    // Platform-independent fake: drop separators/leading slashes, use `/`.
    return path
        .replaceAll('\\', '/')
        .split('/')
        .where((segment) => segment.isNotEmpty)
        .join('/');
  }

  bool hasFolder(String path) => folders.contains(_n(path));
  bool hasFile(String path) => files.containsKey(_n(path));

  void addFolder(String path) {
    final folder = _n(path);
    folders.add(folder);
    // Register every ancestor like a real filesystem does.
    final segments = folder.split('/');
    for (var i = 1; i < segments.length; i++) {
      folders.add(segments.sublist(0, i).join('/'));
    }
  }

  void addFile(String path, String content) {
    final file = _n(path);
    files[file] = content;
    // A file's parent folders exist on a real filesystem too.
    addFolder(file.substring(0, file.lastIndexOf('/')));
  }

  @override
  Future<bool> exists(String path) async => folders.contains(_n(path));

  @override
  Future<List<String>> listImmediateSubfolders(String path) async {
    final prefix = '${_n(path)}/';
    return folders
        .where(
          (f) =>
              f.startsWith(prefix) &&
              !f.substring(prefix.length).contains('/'),
        )
        .map((f) => f.substring(prefix.length))
        .toList()
      ..sort();
  }

  @override
  Future<List<String>> listAllSubfolders(String path) async {
    final prefix = '${_n(path)}/';
    return folders
        .where((f) => f.startsWith(prefix))
        .map((f) => f.substring(prefix.length))
        .toList();
  }

  @override
  Future<List<String>> listFilesRecursive(String path) async {
    final prefix = '${_n(path)}/';
    return files.keys
        .where((f) => f.startsWith(prefix))
        .map((f) => f.substring(prefix.length))
        .toList();
  }

  @override
  Future<List<String>> listDirectFiles(String path) async {
    final prefix = '${_n(path)}/';
    return files.keys
        .where(
          (f) =>
              f.startsWith(prefix) && !f.substring(prefix.length).contains('/'),
        )
        .map((f) => f.substring(prefix.length))
        .toList();
  }

  @override
  Future<void> copyFile(String sourcePath, String targetPath) async {
    files[_n(targetPath)] = files[_n(sourcePath)] ?? '';
  }

  @override
  Future<void> deleteEmptyFolder(String path) async {
    final folder = _n(path);
    folders.remove(folder);
    // mirror the IO implementation: children of a removed folder are gone too
    folders.removeWhere((f) => f.startsWith('$folder/'));
  }

  @override
  Future<void> createDirectory(String path) async {
    folders.add(_n(path));
  }
}

void main() {
  final config = AppGrabConfig(
    baseFolder: 'base',
    destinationFolder: 'dest',
    windowsOutput: AppGrabConfig.defaultWindowsOutput,
    apkOutput: AppGrabConfig.defaultApkOutput,
    aabOutput: AppGrabConfig.defaultAabOutput,
    webOutput: AppGrabConfig.defaultWebOutput,
    vscodeOutput: AppGrabConfig.defaultVscodeOutput,
  );

  test('copyApk flattens matching files into the project folder', () async {
    final storage = _MemoryStorage();
    storage.addFolder('base');
    storage.addFolder('base/demo');
    storage.addFolder('base/demo/build/app/outputs/apk');
    storage.addFile(
      'base/demo/build/app/outputs/apk/release/app-release.apk',
      'apk',
    );
    final service = ProcessService(storage, (_) {});

    final result = await service.copyApk(config);

    expect(result, 'Copied 1 APK file(s) to destination folder(s).');
    expect(storage.hasFile('dest/demo/app-release.apk'), isTrue);
  });

  test('cleanFolders removes nested empty folders, keeps files', () async {
    final storage = _MemoryStorage();
    storage.addFolder('dest');
    storage.addFolder('dest/empty');
    storage.addFolder('dest/withfile');
    storage.addFolder('dest/parent');
    storage.addFolder('dest/parent/child');
    storage.addFile('dest/withfile/a.txt', 'x');
    final service = ProcessService(storage, (_) {});

    final result = await service.cleanFolders(config);

    // Empty leaf folders are removed; the parent of a removed child is then
    // empty too, so it is removed as well. The folder with a file stays.
    expect(result, 'Removed 3 empty folder(s).');
    expect(storage.hasFolder('dest/empty'), isFalse);
    expect(storage.hasFolder('dest/parent/child'), isFalse);
    expect(storage.hasFolder('dest/parent'), isFalse);
    expect(storage.hasFolder('dest/withfile'), isTrue);
    expect(storage.hasFolder('dest'), isTrue);
  });
}
