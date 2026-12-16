import '../app_grab_config.dart';
import 'directory_storage.dart';

DirectoryStorage createDirectoryStorage() {
  throw UnsupportedError(
    'File-system storage is not available on this platform.',
  );
}

Future<bool> isFileSystemSupported() async {
  return false;
}

Future<List<String>> listProjectFolders(AppGrabConfig config) async {
  throw UnsupportedError('Folder listing is not available on this platform.');
}

Future<String> pickDirectoryPath({required String initialDirectory}) async {
  throw UnsupportedError('Directory picker is not available on this platform.');
}

Future<List<String>> pickDirectoryPaths({
  required String initialDirectory,
}) async {
  throw UnsupportedError('Directory picker is not available on this platform.');
}
