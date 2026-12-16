import '../app_grab_config.dart';
import 'directory_storage.dart';
import 'directory_storage_stub.dart'
    if (dart.library.io) 'directory_storage_io.dart'
    if (dart.library.html) 'directory_storage_web.dart'
    as platform;

Future<List<String>> pickProjectFolders(AppGrabConfig config) async {
  try {
    return await platform.pickDirectoryPaths(
      initialDirectory: config.baseFolder,
    );
  } catch (_) {
    return const <String>[];
  }
}

Future<String?> pickFolderPath(String initialDirectory) async {
  try {
    return await platform.pickDirectoryPath(initialDirectory: initialDirectory);
  } catch (_) {
    return null;
  }
}

DirectoryStorage get defaultStorage => platform.createDirectoryStorage();
