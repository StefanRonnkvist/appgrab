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
              '<destination>/<project>. It does not build projects, publish '
              'releases, or delete source artifacts.',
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
              'names, e.g. "myapp other") to limit the Folders card to project '
              'folders whose names contain one of the terms. Leave it empty to '
              'list every folder. The filter only changes what is listed; the '
              'ticked folders are always what gets processed.',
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
              'The selected count is shown below the list. Only the selected '
              'folders are processed, in Automatic and Manual alike.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.play_circle_outline,
          title: '5. Run Automatic or Manual',
          body:
              'Automatic > Proceed runs the full workflow on the selected '
              'folders: create project folders, Windows (.exe/.msix/.dll) files, '
              'Android .apk, .aab, web build, scripts/tool .ps1 files, '
              'store_listing files, VS Code .json files, matching Play Store '
              'icons, and empty-folder cleanup. A '
              'missing output or failed step does not stop later steps. Manual '
              'runs any one of the same steps on its own, also only for the '
              'selected folders. With nothing selected, no step runs and the '
              'Process card asks you to select folders.',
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
              'android/play-store/512x512.png. Its matching project must be '
              'selected and have build/web. The icon is copied into the source '
              'web build and the destination web folder. Unselected projects '
              'are left untouched.',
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
              'tab. Clean Folders only removes empty subfolders inside the '
              'destination folders of the selected projects (including an empty '
              'project folder); it never removes the destination itself or '
              'touches unselected projects.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.cloud_outlined,
          title: 'Internet features',
          body:
              'At startup the app posts its app name, package name, developer '
              'name, and build date to stefanronnkvist.com. On the Information '
              'tab, Upload App Data sends the same details again, Contact opens '
              'the support form, and Responses fetches this app\'s submissions '
              'from stefanronnkvist.com. The Privacy Policy tab displays the '
              'privacy policy text in-app (no network request): the dialog can '
              'be closed with its close button to return to the app, and '
              'leaves the current tab unchanged. File collection works '
              'offline.',
        ),
      ],
    );
  }
}
