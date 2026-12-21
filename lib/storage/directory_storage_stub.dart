import 'directory_storage.dart';

DirectoryStorage createDirectoryStorage() {
  throw UnsupportedError(
    'File-system storage is not available on this platform.',
  );
}

Future<bool> isFileSystemSupported() async {
  return false;
}



Future<String> pickDirectoryPath({required String initialDirectory}) async {
  throw UnsupportedError('Directory picker is not available on this platform.');
}
