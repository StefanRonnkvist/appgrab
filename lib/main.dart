import 'package:material_ui/material_ui.dart';

import 'app_grab_config.dart';
import 'process/process_service.dart';
import 'services/support_service.dart';
import 'storage/directory_storage.dart';
import 'storage/directory_storage_stub.dart'
    if (dart.library.io) 'storage/directory_storage_io.dart'
    if (dart.library.html) 'storage/directory_storage_web.dart'
    as platform;

import 'storage/settings_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AppGrabRoot());
}

class AppGrabApp extends StatelessWidget {
  const AppGrabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'App Grab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0175C2),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0175C2),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const AppPage(),
      const HelpPage(),
      const InformationPage(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('App Grab'),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: () => _showSettingsDialog(context),
              icon: const Icon(Icons.settings),
              label: const Text('Settings'),
            ),
          ),
        ],
      ),
      body: IndexedStack(index: _tabIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (index) => setState(() => _tabIndex = index),
        destinations: const <NavigationDestination>[
          NavigationDestination(icon: Icon(Icons.apps), label: 'App'),
          NavigationDestination(icon: Icon(Icons.help_outline), label: 'Help'),
          NavigationDestination(
            icon: Icon(Icons.info_outline),
            label: 'Information',
          ),
        ],
      ),
    );
  }

  Future<void> _showSettingsDialog(BuildContext context) async {
    final controller = AppGrabControllerScope.of(context);
    await controller.editSettings(context);
  }
}

class AppGrabControllerScope extends InheritedNotifier<AppGrabController> {
  const AppGrabControllerScope({
    super.key,
    required AppGrabController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppGrabController of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AppGrabControllerScope>();
    assert(scope != null, 'AppGrabControllerScope was not found.');
    return scope!.notifier!;
  }
}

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

  AppGrabConfig _config = AppGrabConfig.defaults;
  AppGrabConfig get config => _config;

  bool _loading = true;
  bool get loading => _loading;

  bool _fileSystemSupported = false;
  bool get fileSystemSupported => _fileSystemSupported;

  List<String> _folders = const <String>[];
  List<String> get folders => _folders;

  Set<String> _selectedFolders = <String>{};
  Set<String> get selectedFolders => _selectedFolders;

  final List<String> _logs = <String>[];
  List<String> get logs => List<String>.unmodifiable(_logs);

  String _status = '';
  String get status => _status;

  bool _busy = false;
  bool get busy => _busy;

  String _supportError = '';
  List<SupportSubmission> _submissions = const <SupportSubmission>[];
  List<SupportSubmission> get submissions => _submissions;

  bool _loadingSubmissions = false;
  bool get loadingSubmissions => _loadingSubmissions;

  Future<void> initialize() async {
    _loading = true;
    notifyListeners();
    try {
      _config = await _settingsStore.load();
      _fileSystemSupported = await platform.isFileSystemSupported();
      await reloadFolders();
    } finally {
      _loading = false;
      notifyListeners();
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
      _folders = await platform.listProjectFolders(_config);
      _selectedFolders = _selectedFolders.where(_folders.contains).toSet();
      _supportError = '';
    } catch (error) {
      _folders = const <String>[];
      _selectedFolders = <String>{};
      _supportError = _formatError(error);
    }
    notifyListeners();
  }

  Future<void> saveConfig(AppGrabConfig updated) async {
    _config = updated;
    await _settingsStore.save(updated);
    await reloadFolders();
    _logs.add('Saved settings. Base: ${updated.baseFolder}');
    _status = 'Settings saved.';
    notifyListeners();
  }

  void toggleSelected(String folder) {
    if (_selectedFolders.contains(folder)) {
      _selectedFolders.remove(folder);
    } else {
      _selectedFolders.add(folder);
    }
    notifyListeners();
  }

  void selectAll() {
    _selectedFolders = _folders.toSet();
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
        return 'No summary folders selected. Select folders in the Folders tab.';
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
    return _folders.where(_selectedFolders.contains).toList(growable: false);
  }

  Future<void> editSettings(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final controllers = <String, TextEditingController>{
      'baseFolder': TextEditingController(text: _config.baseFolder),
      'destinationFolder': TextEditingController(
        text: _config.destinationFolder,
      ),
      'windowsOutput': TextEditingController(text: _config.windowsOutput),
      'apkOutput': TextEditingController(text: _config.apkOutput),
      'aabOutput': TextEditingController(text: _config.aabOutput),
      'webOutput': TextEditingController(text: _config.webOutput),
      'vscodeOutput': TextEditingController(text: _config.vscodeOutput),
    };
    final result = await showDialog<AppGrabConfig>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Settings'),
          content: SizedBox(
            width: 560,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _settingsField(
                      controllers['baseFolder']!,
                      'Base Folder',
                      hint: r'G:\My Drive',
                    ),
                    _settingsField(
                      controllers['destinationFolder']!,
                      'Destination Folder',
                      hint: r'G:\My Drive',
                    ),
                    _settingsField(
                      controllers['windowsOutput']!,
                      'Windows EXE/MSIX Output',
                      hint: AppGrabConfig.defaultWindowsOutput,
                    ),
                    _settingsField(
                      controllers['apkOutput']!,
                      'Android APK Output',
                      hint: AppGrabConfig.defaultApkOutput,
                    ),
                    _settingsField(
                      controllers['aabOutput']!,
                      'Android AAB Output',
                      hint: AppGrabConfig.defaultAabOutput,
                    ),
                    _settingsField(
                      controllers['webOutput']!,
                      'Web Output',
                      hint: AppGrabConfig.defaultWebOutput,
                    ),
                    _settingsField(
                      controllers['vscodeOutput']!,
                      'VS Code Output',
                      hint: AppGrabConfig.defaultVscodeOutput,
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () async {
                final current = AppGrabConfig(
                  baseFolder: controllers['baseFolder']!.text.trim(),
                  destinationFolder:
                      controllers['destinationFolder']!.text.trim(),
                  windowsOutput: controllers['windowsOutput']!.text.trim(),
                  apkOutput: controllers['apkOutput']!.text.trim(),
                  aabOutput: controllers['aabOutput']!.text.trim(),
                  webOutput: controllers['webOutput']!.text.trim(),
                  vscodeOutput: controllers['vscodeOutput']!.text.trim(),
                );
                try {
                  final picked = await platform.pickDirectoryPath(
                    initialDirectory: current.baseFolder,
                  );
                  controllers['baseFolder']!.text = picked;
                } catch (error) {
                  setStatus(_formatError(error));
                }
              },
              child: const Text('Browse'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.of(dialogContext).pop(
                    AppGrabConfig(
                      baseFolder: controllers['baseFolder']!.text.trim(),
                      destinationFolder: controllers['destinationFolder']!.text
                          .trim(),
                      windowsOutput: controllers['windowsOutput']!.text.trim(),
                      apkOutput: controllers['apkOutput']!.text.trim(),
                      aabOutput: controllers['aabOutput']!.text.trim(),
                      webOutput: controllers['webOutput']!.text.trim(),
                      vscodeOutput: controllers['vscodeOutput']!.text.trim(),
                    ),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
    for (final controller in controllers.values) {
      controller.dispose();
    }
    if (result != null) {
      await saveConfig(result);
    }
  }

  Widget _settingsField(
    TextEditingController controller,
    String label, {
    String? hint,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Future<void> openContact() async {
    try {
      await _supportService.openContactPage();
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

  Future<void> pickFolder(String key, AppGrabConfig current) async {
    try {
      final path = await platform.pickDirectoryPath(
        initialDirectory: current.baseFolder,
      );
      _addLog('Selected $key: $path');
      notifyListeners();
    } catch (error) {
      _status = _formatError(error);
      _addLog(_status);
      notifyListeners();
    }
  }

  Future<void> applyConfig(Map<String, String> values) async {
    await saveConfig(AppGrabConfig.fromPreferencesMap(values));
  }

  void setStatus(String value) {
    _status = value;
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

  String _formatError(Object error) {
    final text = error.toString();
    return text.startsWith('Exception: ') ? text.substring(11) : text;
  }
}

class AppPage extends StatefulWidget {
  const AppPage({super.key});

  @override
  State<AppPage> createState() => _AppPageState();
}

class _AppPageState extends State<AppPage> {
  bool _automaticExpanded = true;
  bool _manualExpanded = false;

  @override
  Widget build(BuildContext context) {
    final controller = AppGrabControllerScope.of(context);
    if (controller.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        _InfoCard(
          icon: Icons.info_outline,
          title: 'Purpose',
          body:
              'Collect release artifacts from selected Flutter projects and '
              'organize them in a destination folder.',
        ),
        if (!controller.fileSystemSupported) ...<Widget>[
          const SizedBox(height: 12),
          const _BannerCard(
            title: 'Limited on this platform',
            body:
                'Web builds run in the browser and cannot read or write local '
                'folders. Use the Windows or Android app for file collection.',
          ),
        ],
        const SizedBox(height: 12),
        _ConfigSummary(controller: controller),
        const SizedBox(height: 12),
        _FoldersCard(controller: controller),
        const SizedBox(height: 12),
        Card(
          child: ExpansionTile(
            initiallyExpanded: _automaticExpanded,
            onExpansionChanged: (value) =>
                setState(() => _automaticExpanded = value),
            leading: const Icon(Icons.play_arrow),
            title: const Text('Automatic'),
            subtitle: const Text(
              'Copy all configured outputs, icons, listings, and clean empty '
              'folders.',
            ),
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: _ProcessButton(
                  label: 'Proceed',
                  icon: Icons.play_circle_outline,
                  onPressed: controller.busy ? null : controller.runAutomatic,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ExpansionTile(
            initiallyExpanded: _manualExpanded,
            onExpansionChanged: (value) =>
                setState(() => _manualExpanded = value),
            leading: const Icon(Icons.build_outlined),
            title: const Text('Manual'),
            subtitle: const Text('Individual copy operations and cleanup.'),
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: _ManualActions(controller: controller),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _ProcessLog(controller: controller),
      ],
    );
  }
}

class _ConfigSummary extends StatelessWidget {
  const _ConfigSummary({required this.controller});

  final AppGrabController controller;

  @override
  Widget build(BuildContext context) {
    final config = controller.config;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(Icons.folder_open),
                const SizedBox(width: 8),
                Text(
                  'Source and Destination',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                OutlinedButton.icon(
                  onPressed: () => controller.reloadFolders(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _KeyValue(label: 'Base Folder', value: config.baseFolder),
            _KeyValue(
              label: 'Destination Folder',
              value: config.destinationFolder,
            ),
            _KeyValue(label: 'Windows Output', value: config.windowsOutput),
            _KeyValue(label: 'Android APK Output', value: config.apkOutput),
            _KeyValue(label: 'Android AAB Output', value: config.aabOutput),
            _KeyValue(label: 'Web Output', value: config.webOutput),
            _KeyValue(label: 'VS Code Output', value: config.vscodeOutput),
          ],
        ),
      ),
    );
  }
}

class _KeyValue extends StatelessWidget {
  const _KeyValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 150,
            child: Text(label, style: Theme.of(context).textTheme.labelLarge),
          ),
          Expanded(
            child: SelectableText(
              value.isEmpty ? '(not set)' : value,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
    );
  }
}

class _FoldersCard extends StatelessWidget {
  const _FoldersCard({required this.controller});

  final AppGrabController controller;

  @override
  Widget build(BuildContext context) {
    final folders = controller.folders;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(Icons.view_list_outlined),
                const SizedBox(width: 8),
                Text('Folders', style: Theme.of(context).textTheme.titleMedium),
                const Spacer(),
                TextButton(
                  onPressed: controller.selectAll,
                  child: const Text('Select All'),
                ),
                TextButton(
                  onPressed: controller.clearSelection,
                  child: const Text('Clear'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Only immediate subfolders of the base folder are listed.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            if (folders.isEmpty)
              const Text('No folders found in the base folder.')
            else
              ...folders.map(
                (folder) => CheckboxListTile(
                  value: controller.selectedFolders.contains(folder),
                  onChanged: (_) => controller.toggleSelected(folder),
                  title: Text(folder),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'Selected: ${controller.selectedFolders.length}',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ManualActions extends StatelessWidget {
  const _ManualActions({required this.controller});

  final AppGrabController controller;

  @override
  Widget build(BuildContext context) {
    final service = ProcessService(controller._storage, controller._addLog);
    final selected = controller._orderedSelection();
    final config = controller.config;
    final actions = <_ManualAction>[
      _ManualAction(
        'Copy Windows EXE/MSIX',
        Icons.desktop_windows_outlined,
        () => service.copyWindows(config),
      ),
      _ManualAction(
        'Copy Android APK',
        Icons.android,
        () => service.copyApk(config),
      ),
      _ManualAction(
        'Copy Android AAB',
        Icons.shopping_bag_outlined,
        () => service.copyAab(config),
      ),
      _ManualAction(
        'Copy Web Contents',
        Icons.language,
        () => service.copyWeb(config),
      ),
      _ManualAction(
        'Copy Scripts and Tool Files',
        Icons.code,
        () => service.copyScriptsAndTool(config),
      ),
      _ManualAction(
        'Copy Store Listing',
        Icons.storefront_outlined,
        () => service.copyStoreListing(config, selected),
      ),
      _ManualAction(
        'Copy JSON Files',
        Icons.data_object,
        () => service.copyJsonFiles(config, selected),
      ),
      _ManualAction(
        'Copy Play Store Icons to Web',
        Icons.image_outlined,
        () => service.copyPlayStoreIconsToWeb(config),
      ),
      _ManualAction(
        'Clean Folders',
        Icons.cleaning_services_outlined,
        () => service.cleanFolders(config),
      ),
      _ManualAction(
        'Create Project Folders',
        Icons.create_new_folder_outlined,
        () => service.createProjectFolders(config),
      ),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: actions
          .map(
            (action) => FilledButton.tonalIcon(
              onPressed: controller.busy
                  ? null
                  : () => controller.runManual(action.label, action.action),
              icon: Icon(action.icon),
              label: Text(action.label),
            ),
          )
          .toList(growable: false),
    );
  }
}

class _ManualAction {
  _ManualAction(this.label, this.icon, this.action);

  final String label;
  final IconData icon;
  final Future<String> Function() action;
}

class _ProcessLog extends StatelessWidget {
  const _ProcessLog({required this.controller});

  final AppGrabController controller;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(Icons.history),
                const SizedBox(width: 8),
                Text('Process', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(width: 8),
                if (controller.busy)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (controller.status.isNotEmpty) ...<Widget>[
              SelectableText(
                controller.status,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
            ],
            if (controller.logs.isEmpty)
              const Text('No process steps have run yet.')
            else
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 320),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    controller.logs.join('\n'),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProcessButton extends StatelessWidget {
  const _ProcessButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(body),
      ),
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.errorContainer,
      child: ListTile(
        leading: Icon(
          Icons.warning_amber_rounded,
          color: scheme.onErrorContainer,
        ),
        title: Text(title, style: TextStyle(color: scheme.onErrorContainer)),
        subtitle: Text(body, style: TextStyle(color: scheme.onErrorContainer)),
      ),
    );
  }
}

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: const <Widget>[
        _InfoCard(
          icon: Icons.inventory_2_outlined,
          title: 'Collect existing project files',
          body:
              'App Grab copies release artifacts and support files into '
              '<destination>/<project>. It does not build, publish, upload, or '
              'delete source artifacts.',
        ),
        SizedBox(height: 12),
        _InfoCard(
          icon: Icons.tune,
          title: '1. Set paths and select projects',
          body:
              'Open Settings to choose a base folder, destination, and '
              'project-relative output paths. APK and AAB settings are file '
              'paths; App Grab searches their parent folders. Settings persist '
              'between sessions. Select projects from App > Folders; only '
              'immediate subfolders of the base folder are listed.',
        ),
        SizedBox(height: 12),
        _InfoCard(
          icon: Icons.build_circle_outlined,
          title: '2. Build outputs first',
          body:
              'Build the Windows, Android, or web release outputs you need. '
              'App Grab only collects files that already exist.',
        ),
        SizedBox(height: 12),
        _InfoCard(
          icon: Icons.play_circle_outline,
          title: '3. Run Automatic or Manual',
          body:
              'In App > Process, choose Automatic > Proceed for the complete '
              'workflow, or expand Manual to create project folders, copy one '
              'output type, or clean empty destination folders. Automatic '
              'copies Windows EXE/MSIX/DLL, APK, AAB, web builds, scripts and '
              'tool files, store listings, and VS Code JSON; it also adds '
              'matching icons to web builds and cleans empty folders. A '
              'missing output or failed step does not stop later steps.',
        ),
        SizedBox(height: 12),
        _InfoCard(
          icon: Icons.folder_copy_outlined,
          title: 'Destination layout',
          body:
              'Windows, APK, and AAB files are flattened into each project '
              'folder. Web builds and store_listing folders keep their '
              'structure. Direct .ps1/.json files from scripts and tool '
              'retain those folder names; nested files are skipped. VS Code '
              'JSON keeps its folder structure under .vscode.',
        ),
        SizedBox(height: 12),
        _InfoCard(
          icon: Icons.image_outlined,
          title: 'Play Store icons',
          body:
              'A sibling folder containing -icons or legacy -incons in its '
              'name can provide android/play_store_512.png. The matching '
              'project must have build/web. This action scans the whole base '
              'folder, ignores project selection, and writes the icon into the '
              'source web build before it is copied. It does not add icons to '
              'store listings.',
        ),
        SizedBox(height: 12),
        _InfoCard(
          icon: Icons.security_outlined,
          title: 'File safety and progress',
          body:
              'Copies replace same-path destination files. Flattened files '
              'with duplicate names overwrite one another. Source files are '
              'not deleted; adding a matched icon to build/web is the only '
              'source project write. Copy paths and results appear in Process. '
              'Clean Folders scans the entire destination and removes only '
              'empty subfolders; it never removes the destination itself.',
        ),
        SizedBox(height: 12),
        _InfoCard(
          icon: Icons.cloud_outlined,
          title: 'Online support',
          body:
              'Information > Contact sends support questions; Information > '
              'Responses fetches submissions associated with this app package. '
              'Both need an internet connection. File collection works '
              'offline.',
        ),
      ],
    );
  }
}

class InformationPage extends StatelessWidget {
  const InformationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppGrabControllerScope.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        const Card(
          child: ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('About'),
            subtitle: Text(
              'App Grab collects Flutter release files into organized project '
              'folders. Version 0.1.50.',
            ),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.mail_outline),
            title: const Text('Contact'),
            subtitle: const Text(
              'Open the support form on stefanronnkvist.com.',
            ),
            trailing: const Icon(Icons.open_in_new),
            onTap: controller.openContact,
          ),
        ),
        if (controller._supportError.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          _BannerCard(title: 'Support', body: controller._supportError),
        ],
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.forum_outlined),
            title: const Text('Responses'),
            subtitle: const Text(
              'Fetch submissions associated with this app package.',
            ),
            trailing: controller.loadingSubmissions
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download_outlined),
            onTap: controller.loadingSubmissions
                ? null
                : controller.loadSubmissions,
          ),
        ),
        const SizedBox(height: 8),
        if (controller.submissions.isEmpty)
          const Card(
            child: ListTile(
              leading: Icon(Icons.inbox_outlined),
              title: Text('No inquiries available'),
            ),
          )
        else
          ...controller.submissions.map(
            (item) => Card(
              child: ListTile(
                leading: const Icon(Icons.mark_email_unread_outlined),
                title: Text(
                  item.name.isEmpty
                      ? (item.email.isEmpty ? 'Response' : item.email)
                      : item.name,
                ),
                subtitle: Text(
                  <String>[
                    if (item.email.isNotEmpty) item.email,
                    if (item.message.isNotEmpty) item.message,
                    if (item.response.isNotEmpty) 'Reply: ${item.response}',
                  ].join('\n'),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class AppGrabRoot extends StatefulWidget {
  const AppGrabRoot({super.key});

  @override
  State<AppGrabRoot> createState() => _AppGrabRootState();
}

class _AppGrabRootState extends State<AppGrabRoot> {
  late final AppGrabController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AppGrabController();
    _controller.initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppGrabControllerScope(
      controller: _controller,
      child: MaterialApp(
        title: 'App Grab',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF0175C2),
            brightness: Brightness.light,
          ),
          useMaterial3: true,
        ),
        darkTheme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF0175C2),
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
        ),
        home: const HomeShell(),
      ),
    );
  }
}
