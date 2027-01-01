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
              'App Grab copies existing Flutter release files into '
              '<destination>/<project>, using one folder per selected project. '
              'It does not build projects, publish releases, or delete source '
              'artifacts.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.devices_outlined,
          title: 'Platforms',
          body:
              'Windows, macOS, Android, and iOS read and write local folders. '
              'The web app shows the same interface, but browsers cannot access '
              'local folders, so collection is unavailable there.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.tune,
          title: '1. Set paths in Settings',
          body:
              'Use Settings (top right) to set the Base Folder and Destination '
              'Folder. Both have a Browse button. Settings are saved between '
              'sessions.\n\n'
              'Project-relative output paths are optional. Leave a field empty to '
              'use its default:\n'
              '- Windows EXE/MSIX Output: \\build\\windows\\x64\\runner\\Release\n'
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
              'The Project Filter in Settings accepts space- or comma-separated '
              'terms. Only Base Folder subfolders whose names contain a term '
              'are listed. Leave it empty to list all folders. The filter changes '
              'which folders are shown; only ticked folders are processed.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.build_circle_outlined,
          title: '3. Build outputs first',
          body:
              'Build the platform outputs you need before collecting. App Grab '
              'only copies files that already exist and skips missing outputs '
              'without stopping the workflow.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.view_list_outlined,
          title: '4. Select folders on the App tab',
          body:
              'The Folders card lists the immediate Base Folder subfolders that '
              'match the Project Filter. Tick projects or use Select All and '
              'Clear. Refresh reloads the list. The selected count is shown '
              'below the folders. Only the selected folders are processed, in '
              'Automatic and Manual alike.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.play_circle_outline,
          title: '5. Run Automatic or Manual',
          body:
              'Automatic > Proceed runs the workflow in this order: create '
              'project folders, copy Windows .exe/.msix/.dll, APK, AAB, web '
              'build contents, direct .ps1 files from scripts and tool, direct '
              '.json files from store_listing, the full store_listing folder, '
              '.json files from .vscode, matching Play Store icons when enabled, '
              'and clean empty destination folders. A missing output or failed '
              'step does not stop later steps.\n\n'
              'Manual runs one of the same steps on its own. Create Project '
              'Folders is shown last in Manual. With nothing selected, no step '
              'runs and the Process card asks you to select folders.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.history,
          title: 'Process card',
          body:
              'The Process card at the bottom of the App tab shows the current '
              'status and a timestamped log of the workflow.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.folder_copy_outlined,
          title: 'Destination layout',
          body:
              'Windows .exe/.msix/.dll, APK, and AAB files are flattened into '
              '<destination>/<project>. Web contents go to <project>/web. Direct '
              '.ps1 files in scripts and tool go to their same-named folders, '
              'direct .json files in store_listing go to '
              '<project>/store_listing, and the full store_listing folder keeps '
              'its nested structure. .vscode .json files keep their structure.\n\n'
              'APK and AAB settings are file paths, and App Grab searches their '
              'parent folders. The Windows path can be the Release folder or a '
              'file inside it; release folders are searched recursively.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.image_outlined,
          title: 'Play Store icons',
          body:
              'Enable Copy Play Store icons in Settings to include the step in '
              'Automatic. When disabled, the step is skipped and its Manual button '
              'is hidden. The icons folder must start with the same app folder '
              'name and sit in the same upper folder, e.g. myapp and myapp-icons. '
              'The default suffix is -icons, the source is '
              '\\android\\play-store\\512x512.png, and the icon is written as '
              '512x512.png into the source web build and destination web folder. '
              'The matching project must be selected and have build/web.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.description_outlined,
          title: 'Store listing folder',
          body:
              'Create store_listing inside each app folder and put text documents '
              'describing the app there, such as '
              'google_play_short_description.txt and '
              'google_play_full_description.txt. The Store Listing step copies '
              'that folder, including nested files, to '
              '<destination>/<project>/store_listing.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.security_outlined,
          title: 'File safety and progress',
          body:
              'Copies replace same-path destination files, and flattened files '
              'with duplicate names overwrite one another. Source files are not '
              'deleted; writing a Play Store icon into build/web is the only '
              'source change. Clean Folders removes only empty subfolders inside '
              'the destination folders of selected projects, including an empty '
              'project folder. It never removes the destination itself or touches '
              'unselected projects.',
        ),
        SizedBox(height: 12),
        InfoCard(
          icon: Icons.cloud_outlined,
          title: 'Internet features',
          body:
              'At startup the app posts its app name, package name, developer '
              'name, and build date to stefanronnkvist.com. The report is '
              'best-effort and skipped when offline. Information > Upload App '
              'Data sends those details again, Contact opens contact.php, and '
              'Responses fetches submissions.csv. Privacy Policy is an action, '
              'not a page: it opens the bundled policy in a dialog over the '
              'current tab with no network request and returns to the same tab '
              'when closed. File collection works offline.',
        ),
      ],
    );
  }
}
