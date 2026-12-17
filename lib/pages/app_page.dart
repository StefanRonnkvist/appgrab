import 'package:material_ui/material_ui.dart';

import '../app_grab_app.dart';
import '../controllers/app_grab_controller.dart';
import '../process/process_service.dart';
import '../widgets/info_cards.dart';

/// The App tab: purpose, path summary, folders, automatic/manual actions, log.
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
        const InfoCard(
          icon: Icons.info_outline,
          title: 'Purpose',
          body:
              'Collect release artifacts from selected Flutter projects and '
              'organize them in a destination folder.',
        ),
        if (!controller.fileSystemSupported) ...<Widget>[
          const SizedBox(height: 12),
          const BannerCard(
            title: 'Limited on this platform',
            body:
                'Web builds run in the browser and cannot read or write local '
                'folders. Use the Windows, macOS, Android, or iOS app for file '
                'collection.',
          ),
        ],
        if (controller.folderError.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          BannerCard(title: 'Folders', body: controller.folderError),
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
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: controller.busy ? null : controller.runAutomatic,
                    icon: const Icon(Icons.play_circle_outline),
                    label: const Text('Proceed'),
                  ),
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
            if (config.projectFilter.trim().isNotEmpty)
              KeyValueRow(label: 'Project Filter', value: config.projectFilter),
            KeyValueRow(label: 'Base Folder', value: config.baseFolder),
            KeyValueRow(
              label: 'Destination Folder',
              value: config.destinationFolder,
            ),
            KeyValueRow(label: 'Windows Output', value: config.windowsOutput),
            KeyValueRow(label: 'Android APK Output', value: config.apkOutput),
            KeyValueRow(label: 'Android AAB Output', value: config.aabOutput),
            KeyValueRow(label: 'Web Output', value: config.webOutput),
            KeyValueRow(label: 'VS Code Output', value: config.vscodeOutput),
          ],
        ),
      ),
    );
  }
}

class _FoldersCard extends StatelessWidget {
  const _FoldersCard({required this.controller});

  final AppGrabController controller;

  @override
  Widget build(BuildContext context) {
    final folders = controller.visibleFolders;
    final filter = controller.config.projectFilter.trim();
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
              filter.isEmpty
                  ? 'Only immediate subfolders of the base folder are listed.'
                  : 'Filtered by "$filter" (${folders.length} of '
                        '${controller.folders.length} folders). Edit the '
                        'Project Filter in Settings.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            if (folders.isEmpty)
              Text(
                controller.folders.isEmpty
                    ? 'No folders found in the base folder.'
                    : 'No folders match the Project Filter.',
              )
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

class _ManualAction {
  _ManualAction(this.label, this.icon, this.action);

  final String label;
  final IconData icon;
  final Future<String> Function() action;
}

class _ManualActions extends StatelessWidget {
  const _ManualActions({required this.controller});

  final AppGrabController controller;

  @override
  Widget build(BuildContext context) {
    final service = ProcessService(controller.storage, controller.addLog);
    final selected = controller.orderedSelection();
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
