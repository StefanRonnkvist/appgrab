import 'package:material_ui/material_ui.dart';

import '../app_grab_config.dart';
import '../storage/platform_storage.dart';

/// Opens the Settings dialog and returns the saved config, or null on cancel.
Future<AppGrabConfig?> showSettingsDialog(
  BuildContext context,
  AppGrabConfig current,
) async {
  final formKey = GlobalKey<FormState>();
  final controllers = <String, TextEditingController>{
    'baseFolder': TextEditingController(text: current.baseFolder),
    'destinationFolder': TextEditingController(text: current.destinationFolder),
    'windowsOutput': TextEditingController(text: current.windowsOutput),
    'apkOutput': TextEditingController(text: current.apkOutput),
    'aabOutput': TextEditingController(text: current.aabOutput),
    'webOutput': TextEditingController(text: current.webOutput),
    'vscodeOutput': TextEditingController(text: current.vscodeOutput),
    'scriptsOutput': TextEditingController(text: current.scriptsOutput),
    'toolOutput': TextEditingController(text: current.toolOutput),
    'storeListingOutput': TextEditingController(
      text: current.storeListingOutput,
    ),
    'projectFilter': TextEditingController(text: current.projectFilter),
  };

  Future<void> browse(String key) async {
    try {
      final picked = await pickDirectory(
        initialDirectory: controllers[key]!.text.trim(),
      );
      controllers[key]!.text = picked;
    } catch (_) {
      // Picker canceled or unavailable on this platform.
    }
  }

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
                  _folderField(
                    controllers['baseFolder']!,
                    'Base Folder',
                    hint: AppGrabConfig.defaults.baseFolder,
                    onBrowse: () => browse('baseFolder'),
                  ),
                  _folderField(
                    controllers['destinationFolder']!,
                    'Destination Folder',
                    hint: AppGrabConfig.defaults.destinationFolder,
                    onBrowse: () => browse('destinationFolder'),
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
                  _settingsField(
                    controllers['scriptsOutput']!,
                    'Scripts Folder',
                    hint: AppGrabConfig.defaultScriptsOutput,
                  ),
                  _settingsField(
                    controllers['toolOutput']!,
                    'Tool Folder',
                    hint: AppGrabConfig.defaultToolOutput,
                  ),
                  _settingsField(
                    controllers['storeListingOutput']!,
                    'Store Listing Folder',
                    hint: AppGrabConfig.defaultStoreListingOutput,
                  ),
                  _settingsField(
                    controllers['projectFilter']!,
                    'Project Filter (optional)',
                    hint:
                        'Space or comma separated names to include, '
                        'e.g. myapp other',
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: <Widget>[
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
                    scriptsOutput: controllers['scriptsOutput']!.text.trim(),
                    toolOutput: controllers['toolOutput']!.text.trim(),
                    storeListingOutput: controllers['storeListingOutput']!.text
                        .trim(),
                    projectFilter: controllers['projectFilter']!.text.trim(),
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
  return result;
}

Widget _folderField(
  TextEditingController controller,
  String label, {
  required String hint,
  required VoidCallback onBrowse,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: TextFormField(
            controller: controller,
            decoration: InputDecoration(
              labelText: label,
              hintText: hint,
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: OutlinedButton(
            onPressed: onBrowse,
            child: const Text('Browse'),
          ),
        ),
      ],
    ),
  );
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
