import 'dart:io';

import 'package:file_picker/file_picker.dart';

import '../app_grab_config.dart';
import 'directory_storage.dart';

DirectoryStorage createDirectoryStorage() {
  return IoDirectoryStorage();
}

Future<bool> isFileSystemSupported() async {
  return true;
}

Future<List<String>> listProjectFolders(AppGrabConfig config) async {
  final storage = IoDirectoryStorage();
  return storage.listImmediateSubfolders(config.baseFolder);
}

Future<String> pickDirectoryPath({required String initialDirectory}) async {
  if (Platform.isWindows) {
    // ignore: deprecated_member_use
    final path = await FilePicker.getDirectoryPath(
      dialogTitle: 'Select folder',
      initialDirectory: initialDirectory.isEmpty ? null : initialDirectory,
    );
    if (path == null || path.isEmpty) {
      throw StateError('Folder selection was canceled.');
    }
    return path;
  }
  if (Platform.isAndroid) {
    final uri = await FilePicker.pickDirectory(dialogTitle: 'Select folder');
    if (uri == null) {
      throw StateError('Folder selection was canceled.');
    }
    if (uri.scheme == 'file') {
      return uri.toFilePath();
    }
    return uri.toString();
  }
  throw UnsupportedError(
    'Folder picker is available on Windows and Android only.',
  );
}

Future<List<String>> pickDirectoryPaths({
  required String initialDirectory,
}) async {
  final path = await pickDirectoryPath(initialDirectory: initialDirectory);
  return <String>[path];
}
