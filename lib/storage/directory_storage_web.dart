import '../app_grab_config.dart';
import 'directory_storage.dart';

class WebDirectoryStorage implements DirectoryStorage {
  WebDirectoryStorage();

  @override
  Future<bool> exists(String path) async => false;

  @override
  Future<List<String>> listImmediateSubfolders(String path) async {
    return const <String>[];
  }

  @override
  Future<List<String>> listAllSubfolders(String path) async {
    return const <String>[];
  }

  @override
  Future<List<String>> listFilesRecursive(String path) async {
    return const <String>[];
  }

  @override
  Future<List<String>> listDirectFiles(String path) async {
    return const <String>[];
  }

  @override
  Future<String> readText(String path) async {
    throw UnsupportedError(
      'Web builds cannot read local folders. Use the Windows or Android app '
      'for file collection.',
    );
  }

  @override
  Future<void> writeText(String path, String contents) async {
    throw UnsupportedError(
      'Web builds cannot write local folders. Use the Windows or Android app '
      'for file collection.',
    );
  }

  @override
  Future<void> copyFile(String sourcePath, String targetPath) async {
    throw UnsupportedError(
      'Web builds cannot copy local folders. Use the Windows or Android app '
      'for file collection.',
    );
  }

  @override
  Future<bool> deleteFileIfEmpty(String path) async {
    throw UnsupportedError(
      'Web builds cannot remove local folders. Use the Windows or Android app '
      'for file collection.',
    );
  }

  @override
  Future<void> deleteFile(String path) async {
    throw UnsupportedError(
      'Web builds cannot remove local files. Use the Windows or Android app '
      'for file collection.',
    );
  }

  @override
  Future<void> createDirectory(String path) async {
    throw UnsupportedError(
      'Web builds cannot create local folders. Use the Windows or Android app '
      'for file collection.',
    );
  }
}

DirectoryStorage createDirectoryStorage() {
  return WebDirectoryStorage();
}

Future<bool> isFileSystemSupported() async {
  return false;
}

Future<List<String>> listProjectFolders(AppGrabConfig config) async {
  return const <String>[];
}

Future<String> pickDirectoryPath({required String initialDirectory}) async {
  throw UnsupportedError('The browser cannot pick local folders.');
}

Future<List<String>> pickDirectoryPaths({
  required String initialDirectory,
}) async {
  return const <String>[];
}
