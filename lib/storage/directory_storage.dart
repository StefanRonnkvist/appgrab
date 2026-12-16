import 'dart:io';

import 'package:path/path.dart' as p;


abstract class DirectoryStorage {
  Future<bool> exists(String path);

  Future<List<String>> listImmediateSubfolders(String path);

  Future<List<String>> listAllSubfolders(String path);

  Future<List<String>> listFilesRecursive(String path);

  Future<List<String>> listDirectFiles(String path);

  Future<String> readText(String path);

  Future<void> writeText(String path, String contents);

  Future<void> copyFile(String sourcePath, String targetPath);

  Future<bool> deleteFileIfEmpty(String path);

  Future<void> deleteFile(String path);

  Future<void> createDirectory(String path);
}

class IoDirectoryStorage implements DirectoryStorage {
  @override
  Future<bool> exists(String path) async {
    return Directory(path).exists();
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
  Future<String> readText(String path) {
    return File(path).readAsString();
  }

  @override
  Future<void> writeText(String path, String contents) async {
    final file = File(path);
    await file.parent.create(recursive: true);
    await file.writeAsString(contents, flush: true);
  }

  @override
  Future<void> copyFile(String sourcePath, String targetPath) async {
    final target = File(targetPath);
    await target.parent.create(recursive: true);
    await File(sourcePath).copy(targetPath);
  }

  @override
  Future<bool> deleteFileIfEmpty(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      return false;
    }
    if (await file.length() > 0) {
      return false;
    }
    await file.delete();
    return true;
  }

  @override
  Future<void> deleteFile(String path) async {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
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

/// Converts project-relative setting values into safe path fragments.
String normalizeRelativePath(String value, {required String fallback}) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) {
    return fallback;
  }
  return trimmed.replaceAll('/', p.separator);
}

bool hasExtension(String path, String extension) {
  return path.toLowerCase().endsWith(extension.toLowerCase());
}

String baseName(String path) {
  return p.basename(path);
}

String joinPath(String base, String relative) {
  return p.join(base, relative);
}

String parentPath(String path) {
  return p.dirname(path);
}
