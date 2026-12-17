import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../app_grab_config.dart';
import '../process/process_service.dart';
import '../services/support_service.dart';
import '../storage/directory_storage.dart';
import '../storage/directory_storage_stub.dart'
    if (dart.library.io) '../storage/directory_storage_io.dart'
    if (dart.library.html) '../storage/directory_storage_web.dart'
    as platform;
import '../storage/settings_store.dart';
import '../widgets/settings_dialog.dart';

/// Application state and actions for the App tab and Settings dialog.
class AppGrabController extends ChangeNotifier {
  AppGrabController({
    SettingsStore? settingsStore,
    SupportService? supportService,
    DirectoryStorage? storage,
  }) : _settingsStore = settingsStore ?? const SettingsStore(),
       _supportService = supportService ?? const SupportService(),
       _storage = storage ?? platform.createDirectoryStorage();

  final SettingsStore _settingsStore;
  final SupportService _supportService;
  final DirectoryStorage _storage;

  /// File-system storage used by the collection steps.
  DirectoryStorage get storage => _storage;

  AppGrabConfig _config = AppGrabConfig.defaults;
  AppGrabConfig get config => _config;

  bool _loading = true;
  bool get loading => _loading;

  bool _fileSystemSupported = false;
  bool get fileSystemSupported => _fileSystemSupported;

  List<String> _folders = const <String>[];
  List<String> get folders => _folders;

  /// The project folders matching [config.projectFilter].
  List<String> get visibleFolders {
    return applyProjectFilter(_folders, _config.projectFilter);
  }

  Set<String> _selectedFolders = <String>{};
  Set<String> get selectedFolders => _selectedFolders;

  final List<String> _logs = <String>[];
  List<String> get logs => List<String>.unmodifiable(_logs);

  String _status = '';
  String get status => _status;

  bool _busy = false;
  bool get busy => _busy;

  /// Error from listing the base folder (shown on the App tab).
  String _folderError = '';
  String get folderError => _folderError;

  /// Error from the Contact / Responses actions (shown on Information).
  String _supportError = '';
  String get supportError => _supportError;

  List<SupportSubmission> _submissions = const <SupportSubmission>[];
  List<SupportSubmission> get submissions => _submissions;

  bool _loadingSubmissions = false;
  bool get loadingSubmissions => _loadingSubmissions;

  String _appVersion = '';
  String get appVersion => _appVersion;

  Future<void> initialize() async {
    _loading = true;
    notifyListeners();
    try {
      _config = await _settingsStore.load();
      _fileSystemSupported = await platform.isFileSystemSupported();
      _appVersion = await _readAppVersion();
      await reloadFolders();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<String> _readAppVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return info.version;
    } catch (_) {
      return '';
    }
  }

  Future<void> reloadFolders() async {
    if (!_fileSystemSupported) {
      _folders = const <String>[];
      _selectedFolders = <String>{};
      notifyListeners();
      return;
    }
    try {
      _folders = await _storage.listImmediateSubfolders(_config.baseFolder);
      _selectedFolders = _selectedFolders.where(_folders.contains).toSet();
      _folderError = '';
    } catch (error) {
      _folders = const <String>[];
      _selectedFolders = <String>{};
      _folderError = _formatError(error);
    }
    notifyListeners();
  }

  Future<void> saveConfig(AppGrabConfig updated) async {
    _config = updated;
    await _settingsStore.save(updated);
    await reloadFolders();
    _addLog('Saved settings. Base: ${updated.baseFolder}');
    _status = 'Settings saved.';
    notifyListeners();
  }

  void _addLog(String message) {
    final timestamp = DateTime.now().toIso8601String().substring(11, 19);
    _logs.add('[$timestamp] $message');
    if (_logs.length > 250) {
      _logs.removeAt(0);
    }
    notifyListeners();
  }

  /// Appends a timestamped line to the Process log.
  void addLog(String message) => _addLog(message);

  void toggleSelected(String folder) {
    if (_selectedFolders.contains(folder)) {
      _selectedFolders.remove(folder);
    } else {
      _selectedFolders.add(folder);
    }
    notifyListeners();
  }

  void selectAll() {
    _selectedFolders = visibleFolders.toSet();
    notifyListeners();
  }

  void clearSelection() {
    _selectedFolders = <String>{};
    notifyListeners();
  }

  Future<void> runAutomatic() async {
    if (_busy) {
      return;
    }
    await _runStep('Automatic', () async {
      final selected = _orderedSelection();
      if (selected.isEmpty) {
        return 'No project folders selected. Select folders in the Folders '
            'card on the App tab.';
      }
      final service = ProcessService(_storage, _addLog);
      final steps = <Future<String> Function()>[
        () => service.createProjectFolders(_config),
        () => service.copyWindows(_config),
        () => service.copyApk(_config),
        () => service.copyAab(_config),
        () => service.copyWeb(_config),
        () => service.copyScriptsAndTool(_config),
        () => service.copyStoreListing(_config, selected),
        () => service.copyJsonFiles(_config, selected),
        () => service.copyPlayStoreIconsToWeb(_config),
        () => service.cleanFolders(_config),
      ];
      final results = <String>[];
      for (final step in steps) {
        try {
          results.add(await step());
        } catch (error) {
          _addLog('Error: ${_formatError(error)}');
        }
      }
      return results.join('\n');
    });
  }

  Future<void> runManual(String label, Future<String> Function() action) async {
    if (_busy) {
      return;
    }
    await _runStep(label, action);
  }

  Future<void> _runStep(String label, Future<String> Function() action) async {
    _busy = true;
    _status = 'Running $label...';
    notifyListeners();
    try {
      final result = await action();
      _status = result;
      _addLog('$label: $result');
    } catch (error) {
      final message = _formatError(error);
      _status = 'Error: $message';
      _addLog('$label failed: $message');
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  List<String> _orderedSelection() {
    return visibleFolders
        .where(_selectedFolders.contains)
        .toList(growable: false);
  }

  /// Selected folders in display order (respecting the Project Filter).
  List<String> orderedSelection() => _orderedSelection();

  Future<void> editSettings(BuildContext context) async {
    final result = await showSettingsDialog(context, _config);
    if (result != null) {
      await saveConfig(result);
    }
  }

  Future<void> openContact() async {
    try {
      await _supportService.openContactPage();
      _supportError = '';
      notifyListeners();
    } catch (error) {
      _supportError = _formatError(error);
      notifyListeners();
    }
  }

  Future<void> loadSubmissions() async {
    _loadingSubmissions = true;
    _supportError = '';
    notifyListeners();
    try {
      _submissions = await _supportService.fetchSubmissions();
    } catch (error) {
      _supportError = _formatError(error);
      _submissions = const <SupportSubmission>[];
    } finally {
      _loadingSubmissions = false;
      notifyListeners();
    }
  }

  String _formatError(Object error) {
    final text = error.toString();
    return text.startsWith('Exception: ') ? text.substring(11) : text;
  }
}
