import 'package:material_ui/material_ui.dart';

import '../widgets/info_cards.dart';

/// The Help tab: a plain-language guide to every part of App Grab.
class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: const <Widget>[
        InfoCard(
          icon: Icons.inventory_2_outlined,
          title: 'What App Grab does',
          body:
              'App Grab copies existing release files into '
              '<destination>/<project>. It does not build, publish, upload, or '
              'delete source artifacts.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.devices_outlined,
          title: 'Platforms',
          body:
              'Windows, macOS, Android, and iOS collect files from local '
              'folders. The web app runs the same UI but browsers cannot '
              'read/write local folders.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.tune,
          title: '1. Set paths in Settings',
          body:
              'Open Settings (top right) to set the Base Folder (the folder that '
              'contains your projects), the Destination Folder, and the '
              'project-relative output paths for Windows, APK, AAB, web, and '
              'VS Code. Base and Destination have a Browse button. APK and AAB '
              'entries are file paths; App Grab searches their parent folders. '
              'The Windows output may be the Release folder or a file path '
              'inside it. Settings are saved between sessions.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.filter_list,
          title: '2. Optional Project Filter',
          body:
              'Add a Project Filter in Settings (space or comma separated '
              'names, e.g. "myapp other") to limit the Folders card and all '
              'collection steps to project folders whose names contain one of '
              'the terms. Leave it empty to include every folder.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.build_circle_outlined,
          title: '3. Build outputs first',
          body:
              'Build the Windows, Android, or web release outputs you need. '
              'App Grab only collects files that already exist.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.view_list_outlined,
          title: '4. Select folders on the App tab',
          body:
              'The Folders card lists the immediate subfolders of the Base '
              'Folder (limited by the Project Filter). Tick the projects to '
              'collect, or use Select All / Clear. Refresh re-reads the folder. '
              'The selected count is shown below the list.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.play_circle_outline,
          title: '5. Run Automatic or Manual',
          body:
              'Automatic > Proceed runs the full workflow: create project '
              'folders, Windows EXE/MSIX/DLL, APK, AAB, web build, scripts/tool '
              '.ps1 files, store_listing files, VS Code JSON, matching Play '
              'Store icons, and empty-folder cleanup. A missing output or '
              'failed step does not stop later steps. Manual runs any one step '
              'on its own.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.folder_copy_outlined,
          title: 'Destination layout',
          body:
              'Windows (.exe, .msix, .dll), APK, and AAB files are flattened '
              'into <destination>/<project>. Web build contents go to '
              '<project>/web, store_listing to <project>/store_listing, and '
              '.vscode to <project>/.vscode with their structure kept. Only '
              'direct .ps1 files in scripts and tool are copied; nested files '
              'are skipped. Only .json files inside .vscode are copied.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.image_outlined,
          title: 'Play Store icons',
          body:
              'A sibling folder whose name contains -icons or -incons (an '
              'immediate subfolder of the Base Folder) can provide '
              'android/play_store_512.png. Its matching project must have '
              'build/web. This step scans the whole Base Folder regardless of '
              'selection and copies the icon into the source web build and the '
              'destination web folder.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.security_outlined,
          title: 'File safety and progress',
          body:
              'Copies replace same-path destination files, and flattened files '
              'with duplicate names overwrite one another. Source files are not '
              'deleted; writing an icon into build/web is the only source '
              'change. Results and paths appear in the Process card on the App '
              'tab. Clean Folders scans the whole destination and removes only '
              'empty subfolders.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.cloud_outlined,
          title: 'Internet features',
          body:
              'At startup the app posts its app name, package name, developer '
              'name, and build date to stefanronnkvist.com. On the Information '
              'tab, Contact opens the support form, and Responses fetches this '
              'app\'s submissions from stefanronnkvist.com. File collection '
              'works offline.',
        ),
      ],
    );
  }
}
