import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../app_grab_config.dart';
import '../process/process_service.dart';
import '../process/process_step.dart';
import '../services/app_data_reporter.dart' as appdata;
import '../services/support_service.dart';
import '../storage/directory_storage.dart';
import '../storage/platform_storage.dart';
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
       _storage = storage ?? createPlatformStorage() {
    _service = ProcessService(_storage, _addLog);
  }

  final SettingsStore _settingsStore;
  final SupportService _supportService;
  final DirectoryStorage _storage;
  late final ProcessService _service;

  /// The single [ProcessService] instance shared by automatic and manual steps.
  ProcessService get service => _service;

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

  bool _uploadingAppData = false;
  bool get uploadingAppData => _uploadingAppData;

  /// Status line from the last manual app-data upload (Information tab).
  String _appDataStatus = '';
  String get appDataStatus => _appDataStatus;

  String _appVersion = '';
  String get appVersion => _appVersion;

  Future<void> initialize() async {
    _loading = true;
    notifyListeners();
    try {
      _config = await _settingsStore.load();
      _fileSystemSupported = await isPlatformFileSystemSupported();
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
      final selected = orderedSelection();
      if (selected.isEmpty) {
        return 'No project folders selected. Select folders in the Folders '
            'card on the App tab.';
      }
      final results = <String>[];
      for (final step in _buildSteps(selected)) {
        if (step.label == _playStoreIconStepLabel &&
            !_config.copyPlayStoreIcons) {
          continue;
        }
        try {
          results.add(await step.action());
        } catch (error) {
          _addLog('Error: ${_formatError(error)}');
        }
      }
      return results.join('\n');
    });
  }

  /// Runs one named step against the current selection. Manual buttons and the
  /// automatic workflow share the same step list.
  Future<void> runManual(String label) async {
    if (_busy) {
      return;
    }
    final step = _buildSteps(orderedSelection())
        .where((candidate) => candidate.label == label)
        .firstOrNull;
    if (step == null) {
      return;
    }
    await _runStep(label, step.action);
  }

  /// The manual buttons. They run the same steps as Automatic, with Create
  /// Project Folders shown last. Play Store Icons is only available in Manual
  /// when enabled in Settings.
  List<ProcessStep> get manualSteps {
    final steps = _buildSteps(const <String>[]);
    final create = steps.where(
      (step) => step.label == 'Create Project Folders',
    );
    return <ProcessStep>[
      ...steps.where(
        (step) =>
            step.label != 'Create Project Folders' &&
            (step.label != _playStoreIconStepLabel ||
                _config.copyPlayStoreIcons),
      ),
      ...create,
    ];
  }

  /// Builds the workflow in automatic order. Every step receives [projects] so
  /// only the selected folders are processed in automatic and manual modes.
  List<ProcessStep> _buildSteps(List<String> projects) {
    final config = _config;
    return <ProcessStep>[
      ProcessStep(
        label: 'Create Project Folders',
        icon: Icons.create_new_folder_outlined,
        action: () => _service.createProjectFolders(config, projects),
      ),
      ProcessStep(
        label: 'Copy Windows EXE/MSIX',
        icon: Icons.desktop_windows_outlined,
        action: () => _service.copyWindows(config, projects),
      ),
      ProcessStep(
        label: 'Copy Android APK',
        icon: Icons.android,
        action: () => _service.copyApk(config, projects),
      ),
      ProcessStep(
        label: 'Copy Android AAB',
        icon: Icons.shopping_bag_outlined,
        action: () => _service.copyAab(config, projects),
      ),
      ProcessStep(
        label: 'Copy Web Contents',
        icon: Icons.language,
        action: () => _service.copyWeb(config, projects),
      ),
      ProcessStep(
        label: 'Copy Scripts and Tool Files',
        icon: Icons.code,
        action: () => _service.copyScriptsAndTool(config, projects),
      ),
      ProcessStep(
        label: 'Copy Store Listing',
        icon: Icons.storefront_outlined,
        action: () => _service.copyStoreListing(config, projects),
      ),
      ProcessStep(
        label: 'Copy JSON Files',
        icon: Icons.data_object,
        action: () => _service.copyJsonFiles(config, projects),
      ),
      ProcessStep(
        label: _playStoreIconStepLabel,
        icon: Icons.image_outlined,
        action: () => _service.copyPlayStoreIconsToWeb(config, projects),
      ),
      ProcessStep(
        label: 'Clean Folders',
        icon: Icons.cleaning_services_outlined,
        action: () => _service.cleanFolders(config, projects),
      ),
    ];
  }

  static const String _playStoreIconStepLabel = 'Copy Play Store Icons to Web';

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

  /// Selected folders in display order (respecting the Project Filter).
  List<String> orderedSelection() =>
      visibleFolders.where(_selectedFolders.contains).toList(growable: false);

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

  /// Uploads the current app data (developer, app name, package name, and
  /// build date) to the appdata endpoint and reports the result.
  Future<void> uploadAppData() async {
    if (_uploadingAppData) {
      return;
    }
    _uploadingAppData = true;
    _appDataStatus = '';
    notifyListeners();
    try {
      final result = await appdata.uploadAppData();
      if (result.ok) {
        _appDataStatus = result.message.isEmpty
            ? 'App data uploaded.'
            : 'App data uploaded: ${result.message}';
      } else {
        final reason = result.statusCode == 0
            ? 'no connection'
            : 'status ${result.statusCode}';
        _appDataStatus = result.message.isEmpty
            ? 'Upload failed ($reason).'
            : 'Upload failed ($reason): ${result.message}';
      }
    } catch (error) {
      _appDataStatus = 'Upload failed: ${_formatError(error)}';
    } finally {
      _uploadingAppData = false;
      notifyListeners();
    }
  }

  String _formatError(Object error) {
    final text = error.toString();
    return text.startsWith('Exception: ') ? text.substring(11) : text;
  }
}
