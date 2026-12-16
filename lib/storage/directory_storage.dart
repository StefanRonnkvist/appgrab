import 'package:path/path.dart' as p;

/// File-system operations used by the collection workflow.
abstract class DirectoryStorage {
  Future<bool> exists(String path);

  Future<List<String>> listImmediateSubfolders(String path);

  Future<List<String>> listAllSubfolders(String path);

  Future<List<String>> listFilesRecursive(String path);

  Future<List<String>> listDirectFiles(String path);

  Future<void> copyFile(String sourcePath, String targetPath);

  Future<void> deleteEmptyFolder(String path);

  Future<void> createDirectory(String path);
}

/// Converts a project-relative setting into a platform path fragment.
///
/// Leading separators are stripped so `p.join(base, project, relative)`
/// treats the result as relative; otherwise `p.join` keeps the leading
/// separator and silently drops the earlier segments on Windows.
String normalizeRelativePath(String value, {required String fallback}) {
  final trimmed = value.trim();
  final source = trimmed.isEmpty ? fallback : trimmed;
  final relative = source
      .replaceAll('\\', '/')
      .replaceFirst(RegExp(r'^/+'), '')
      .replaceAll('/', p.separator);
  return relative.isEmpty ? fallback : relative;
}

bool hasExtension(String path, String extension) {
  return path.toLowerCase().endsWith(extension.toLowerCase());
}
