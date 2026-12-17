@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:appgrab/app_grab_config.dart';
import 'package:appgrab/process/process_service.dart';
import 'package:appgrab/storage/directory_storage_io.dart';

/// Real-filesystem test: drives [ProcessService] through [IoDirectoryStorage]
/// against a temporary source tree and destination folder.
void main() {
  late Directory temp;
  late String base;
  late String dest;
  late AppGrabConfig config;
  late List<String> progress;
  late ProcessService service;

  void writeFile(String path, String content) {
    final file = File(path);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(content);
  }

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('appgrab_it_');
    base = p.join(temp.path, 'base');
    dest = p.join(temp.path, 'dest');
    config = AppGrabConfig(
      baseFolder: base,
      destinationFolder: dest,
      windowsOutput: AppGrabConfig.defaultWindowsOutput,
      apkOutput: AppGrabConfig.defaultApkOutput,
      aabOutput: AppGrabConfig.defaultAabOutput,
      webOutput: AppGrabConfig.defaultWebOutput,
      vscodeOutput: AppGrabConfig.defaultVscodeOutput,
    );
    progress = <String>[];
    service = ProcessService(IoDirectoryStorage(), progress.add);

    // Two projects with a few overlapping outputs.
    const releaseDir = 'build/windows/x64/runner/Release';
    const apkDir = 'build/app/outputs/apk/release';
    const aabDir = 'build/app/outputs/bundle/release';

    // demo: full output set.
    writeFile(p.join(base, 'demo', releaseDir, 'demo.exe'), 'exe');
    writeFile(p.join(base, 'demo', releaseDir, 'data', 'plugin.dll'), 'dll');
    writeFile(p.join(base, 'demo', releaseDir, 'demo.msix'), 'msix');
    writeFile(p.join(base, 'demo', apkDir, 'app-release.apk'), 'apk');
    writeFile(p.join(base, 'demo', aabDir, 'app-release.aab'), 'aab');
    writeFile(p.join(base, 'demo', 'build/web/index.html'), '<html>');
    writeFile(p.join(base, 'demo', 'build/web/assets/app.js'), 'js');
    writeFile(p.join(base, 'demo', 'scripts', 'deploy.ps1'), 'ps1');
    writeFile(p.join(base, 'demo', 'scripts', 'nested', 'deep.ps1'), 'deep');
    writeFile(p.join(base, 'demo', 'tool', 'gen.ps1'), 'gen');
    writeFile(p.join(base, 'demo', 'store_listing', 'short.txt'), 'short');
    writeFile(
      p.join(base, 'demo', 'store_listing', 'facts', 'facts.json'),
      '{}',
    );
    writeFile(p.join(base, 'demo', '.vscode', 'settings.json'), '{}');
    writeFile(p.join(base, 'demo', '.vscode', 'settings.json.bak'), 'skip');

    // other: only an APK and a web build.
    writeFile(p.join(base, 'other', apkDir, 'app-release.apk'), 'apk2');
    writeFile(p.join(base, 'other', 'build/web/index.html'), '<html2>');

    // Sibling icon folder for demo (project must have build/web).
    writeFile(
      p.join(base, 'demo-icons', 'android', 'play_store_512.png'),
      'icon',
    );
  });

  tearDown(() async {
    if (await temp.exists()) {
      await temp.delete(recursive: true);
    }
  });

  test(
    'automatic workflow copies every category into a real destination',
    () async {
      final results = <String>[
        await service.createProjectFolders(config),
        await service.copyWindows(config),
        await service.copyApk(config),
        await service.copyAab(config),
        await service.copyWeb(config),
        await service.copyScriptsAndTool(config),
        await service.copyStoreListing(config, <String>['demo']),
        await service.copyJsonFiles(config, <String>['demo']),
        await service.copyPlayStoreIconsToWeb(config),
        await service.cleanFolders(config),
      ];

      bool has(String relative) => File(p.join(dest, relative)).existsSync();
      String read(String relative) =>
          File(p.join(dest, relative)).readAsStringSync();

      // Flattened Windows / APK / AAB files.
      expect(has('demo/demo.exe'), isTrue);
      expect(
        has('demo/plugin.dll'),
        isTrue,
        reason: 'flattened data subfolder file',
      );
      expect(has('demo/demo.msix'), isTrue);
      expect(has('demo/app-release.apk'), isTrue);
      expect(has('demo/app-release.aab'), isTrue);
      expect(read('demo/app-release.apk'), 'apk');
      expect(has('other/app-release.apk'), isTrue);
      expect(read('other/app-release.apk'), 'apk2');

      // Web build keeps structure and receives the Play Store icon.
      expect(read('demo/web/index.html'), '<html>');
      expect(read('demo/web/assets/app.js'), 'js');
      expect(read('demo/web/play_store_512.png'), 'icon');
      expect(read('other/web/index.html'), '<html2>');
      expect(has('other/web/play_store_512.png'), isFalse);

      // Icon is also written into the source web build.
      expect(
        File(p.join(base, 'demo', 'build', 'web', 'play_store_512.png'))
            .readAsStringSync(),
        'icon',
      );

      // Direct scripts/tool .ps1, nested one skipped; store_listing copied.
      expect(read('demo/scripts/deploy.ps1'), 'ps1');
      expect(has('demo/scripts/nested/deep.ps1'), isFalse);
      expect(read('demo/tool/gen.ps1'), 'gen');
      expect(read('demo/store_listing/short.txt'), 'short');
      expect(read('demo/store_listing/facts/facts.json'), '{}');

      // Only .json inside .vscode.
      expect(read('demo/.vscode/settings.json'), '{}');
      expect(has('demo/.vscode/settings.json.bak'), isFalse);

      // Every step reported something sensible and nothing threw.
      expect(results.every((line) => line.isNotEmpty), isTrue);
      // `other` only has an APK and a web build; demo has `.vscode` with a
      // skipped non-JSON file (not copied), so the copied `.vscode` keeps one
      // file and nothing should be left empty except any stray folder.
      expect(
        results.last,
        anyOf(
          'No empty folders found to remove.',
          'Removed 1 empty folder(s).',
        ),
      );
      expect(progress, isNotEmpty);
    },
  );

  test(
    'cleanFolders removes empty nested folders but keeps files and root',
    () async {
      Directory(p.join(dest, 'empty', 'nested')).createSync(recursive: true);
      writeFile(p.join(dest, 'keep', 'file.txt'), 'x');

      final result = await service.cleanFolders(config);

      expect(result, 'Removed 2 empty folder(s).');
      expect(Directory(p.join(dest, 'empty')).existsSync(), isFalse);
      expect(Directory(p.join(dest, 'keep')).existsSync(), isTrue);
      expect(File(p.join(dest, 'keep', 'file.txt')).existsSync(), isTrue);
      expect(Directory(dest).existsSync(), isTrue);
    },
  );

  test('missing base folder is reported, not thrown', () async {
    final missing = config.copyWith(
      baseFolder: p.join(temp.path, 'does-not-exist'),
    );

    expect(
      await service.copyWindows(missing),
      'No selected folders to process.',
    );
    expect(await service.copyWeb(missing), 'No selected folders to process.');
    expect(
      await service.copyPlayStoreIconsToWeb(missing),
      'No matching Play Store icons and web folders found.',
    );
  });
}
