import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;

import '../app_grab_config.dart';
import 'directory_storage.dart';

class IoDirectoryStorage implements DirectoryStorage {
  @override
  Future<bool> exists(String path) async {
    if (await Directory(path).exists()) {
      return true;
    }
    return File(path).exists();
  }

  @override
  Future<List<String>> listImmediateSubfolders(String path) async {
    final dir = Directory(path);
    if (!await dir.exists()) {
      return const <String>[];
    }
    final result = <String>[];
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is Directory) {
        result.add(p.basename(entity.path));
      }
    }
    result.sort(_compareNames);
    return result;
  }

  @override
  Future<List<String>> listAllSubfolders(String path) async {
    final dir = Directory(path);
    if (!await dir.exists()) {
      return const <String>[];
    }
    final result = <String>[];
    await _collectSubfolders(dir, path, result);
    result.sort(_compareNames);
    return result;
  }

  Future<void> _collectSubfolders(
    Directory dir,
    String root,
    List<String> output,
  ) async {
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is Directory) {
        output.add(_relative(entity.path, root));
        await _collectSubfolders(entity, root, output);
      }
    }
  }

  @override
  Future<List<String>> listFilesRecursive(String path) async {
    final dir = Directory(path);
    if (!await dir.exists()) {
      return const <String>[];
    }
    final result = <String>[];
    await for (final entity in dir.list(followLinks: false, recursive: true)) {
      if (entity is File) {
        result.add(_relative(entity.path, path));
      }
    }
    result.sort(_compareNames);
    return result;
  }

  @override
  Future<List<String>> listDirectFiles(String path) async {
    final dir = Directory(path);
    if (!await dir.exists()) {
      return const <String>[];
    }
    final result = <String>[];
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File) {
        result.add(p.basename(entity.path));
      }
    }
    result.sort(_compareNames);
    return result;
  }

  @override
  Future<void> copyFile(String sourcePath, String targetPath) async {
    final target = File(targetPath);
    await target.parent.create(recursive: true);
    // Overwrite an existing destination file instead of failing.
    await File(sourcePath).copy(targetPath);
  }

  @override
  Future<void> deleteEmptyFolder(String path) async {
    final dir = Directory(path);
    if (!await dir.exists()) {
      return;
    }
    var empty = true;
    await for (final _ in dir.list(followLinks: false)) {
      empty = false;
      break;
    }
    if (empty) {
      await dir.delete();
    }
  }

  @override
  Future<void> createDirectory(String path) async {
    await Directory(path).create(recursive: true);
  }
}

String _relative(String path, String root) {
  final normalizedPath = p.normalize(path);
  final normalizedRoot = p.normalize(root);
  if (normalizedPath.startsWith(normalizedRoot)) {
    var relative = normalizedPath.substring(normalizedRoot.length);
    relative = relative.replaceAll(RegExp(r'^[\\/]+'), '');
    return relative;
  }
  return p.relative(normalizedPath, from: normalizedRoot);
}

int _compareNames(String a, String b) {
  return a.toLowerCase().compareTo(b.toLowerCase());
}

DirectoryStorage createDirectoryStorage() {
  return IoDirectoryStorage();
}

Future<bool> isFileSystemSupported() async {
  return true;
}

Future<List<String>> listProjectFolders(AppGrabConfig config) async {
  return IoDirectoryStorage().listImmediateSubfolders(config.baseFolder);
}

Future<String> pickDirectoryPath({required String initialDirectory}) async {
  if (!Platform.isWindows &&
      !Platform.isMacOS &&
      !Platform.isLinux &&
      !Platform.isAndroid &&
      !Platform.isIOS) {
    throw UnsupportedError(
      'Folder picker is available on desktop and mobile only.',
    );
  }
  final uri = await FilePicker.pickDirectory(
    dialogTitle: 'Select folder',
    initialDirectory: initialDirectory.isEmpty ? null : initialDirectory,
  );
  if (uri == null) {
    throw StateError('Folder selection was canceled.');
  }
  if (uri.scheme == 'file') {
    return uri.toFilePath();
  }
  return uri.toString();
}
