import '../app_grab_config.dart';
import 'directory_storage.dart';

class WebDirectoryStorage implements DirectoryStorage {
  WebDirectoryStorage();

  Never _unsupported() {
    throw UnsupportedError(
      'Web builds cannot read or write local folders. Use the Windows, macOS, '
      'Android, or iOS app for file collection.',
    );
  }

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
  Future<void> copyFile(String sourcePath, String targetPath) async {
    _unsupported();
  }

  @override
  Future<void> deleteEmptyFolder(String path) async {
    _unsupported();
  }

  @override
  Future<void> createDirectory(String path) async {
    _unsupported();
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
