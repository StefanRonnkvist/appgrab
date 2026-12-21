import 'directory_storage.dart';
import 'directory_storage_stub.dart'
    if (dart.library.io) 'directory_storage_io.dart'
    if (dart.library.html) 'directory_storage_web.dart'
    as platform;

/// Picks the platform storage implementation once, so widgets and the
/// controller do not repeat the conditional import.
DirectoryStorage createPlatformStorage() => platform.createDirectoryStorage();

/// Whether this platform can read/write local folders.
Future<bool> isPlatformFileSystemSupported() =>
    platform.isFileSystemSupported();

/// Opens the native folder picker; throws when canceled or unavailable.
Future<String> pickDirectory({required String initialDirectory}) =>
    platform.pickDirectoryPath(initialDirectory: initialDirectory);
