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
              'releases, or delete source artifacts. It is made for Flutter '
              'projects, which build their outputs into fixed build/ folders.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.devices_outlined,
          title: 'Platforms',
          body:
              'Windows, macOS, Android, and iOS collect files from local '
              'folders. The web app runs the same UI but browsers cannot '
              'read/write local folders, so the App tab shows a notice there.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.tune,
          title: '1. Set paths in Settings',
          body:
              'Open Settings (top right) to set the Base Folder (the folder that '
              'contains your projects) and the Destination Folder. Both have a '
              'Browse button. Settings are saved between sessions.\n\n'
              'Filenames are typed in the Settings dialog and are optional; '
              'leave them empty to use the standard Flutter 3.x output paths:\n'
              '- Windows EXE/MSIX Output: \\build\\windows\\x64\\runner\\Release '
              '(folder)\n'
              '- Android APK Output: '
              '\\build\\app\\outputs\\apk\\release\\app-release.apk\n'
              '- Android AAB Output: '
              '\\build\\app\\outputs\\bundle\\release\\app-release.aab\n'
              '- Web Output: \\build\\web\n'
              '- VS Code Output: \\.vscode\n'
              '- Scripts Folder: \\scripts\n'
              '- Tool Folder: \\tool\n'
              '- Store Listing Folder: \\store_listing',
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
              'App Grab only collects files that already exist, so a missing '
              'output is simply skipped.',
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
              'folders: create project folders, copy Windows (.exe / .msix / '
              '.dll), Android .apk, Android .aab, web build contents, direct '
              '.ps1 files from scripts and tool, store_listing files, VS Code '
              '.json files, matching Play Store icons, and empty-folder '
              'cleanup. A missing output or failed step does not stop later '
              'steps.\n\n'
              'Manual runs any one of the same steps on its own, also only for '
              'the selected folders (Create Project Folders is listed last in '
              'Manual, first in Automatic). With nothing selected, no step runs '
              'and the Process card asks you to select folders.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.history,
          title: 'Process card',
          body:
              'The Process card at the bottom of the App tab shows the current '
              'status and a timestamped log of each step and copied file.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.folder_copy_outlined,
          title: 'Destination layout',
          body:
              'Windows (.exe, .msix, .dll), APK, and AAB files are flattened '
              'into <destination>/<project>. Web build contents go to '
              '<project>/web, store_listing to <project>/store_listing (keeping '
              'its structure), and .vscode to <project>/.vscode. Only direct '
              '.ps1 files in scripts and tool are copied (nested files are '
              'skipped); only direct .json files in store_listing are copied by '
              'the script step; and only .json files inside .vscode are '
              'copied.\n\n'
              'APK and AAB settings are file paths; App Grab searches their '
              'parent folders. The Windows output may be the Release folder or '
              'a file path inside it; the folder is searched recursively either '
              'way.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.image_outlined,
          title: 'Play Store icons',
          body:
              'Enable Copy Play Store icons in Settings to include this step in '
              'the Automatic workflow; turn it off to skip the step (the manual '
              'Copy Play Store Icons to Web button is shown only when enabled). '
              'The app icons folder must start with the same folder name as the '
              'app and be in the same upper folder as the app '
              '(e.g. myapp and myapp-icons side by side). It can provide '
              'the Icon Source Path (default '
              '\\android\\play-store\\512x512.png). Its matching project must be '
              'selected and have build/web. The icon is written as the Icon File '
              'Name (default 512x512.png) into the source web build (optionally '
              'inside the Web Build Subfolder) and the destination web folder '
              '(Destination Web Subfolder, default \\web). Unselected projects are '
              'left untouched.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.description_outlined,
          title: 'Store listing folder',
          body:
              'A store_listing folder should be created inside each app folder '
              'and contain text documents that describe the app (for example, '
              'google_play_short_description.txt and '
              'google_play_full_description.txt). The Store Listing step copies '
              'that folder, including its text documents and nested files, to '
              '<destination>/<project>/store_listing.',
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
              'name, and build date to stefanronnkvist.com; the report never '
              'blocks startup and is skipped when offline. On the Information '
              'tab, Upload App Data sends the same details again, Contact opens '
              'the support form (contact.php), and Responses fetches '
              'submissions.csv from stefanronnkvist.com. The Privacy Policy tab '
              'is an action, not a page: it opens the policy text in a dialog '
              'over the current tab (no network request), and its close button '
              'returns to the app with the current tab unchanged. File '
              'collection works offline.',
        ),
      ],
    );
  }
}
