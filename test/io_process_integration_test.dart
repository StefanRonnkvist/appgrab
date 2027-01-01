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
    config = AppGrabConfig(baseFolder: base, destinationFolder: dest);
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
      p.join(base, 'demo-icons', 'android', 'play-store', '512x512.png'),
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
      const selected = <String>['demo', 'other'];
      final results = <String>[
        await service.createProjectFolders(config, selected),
        await service.copyWindows(config, selected),
        await service.copyApk(config, selected),
        await service.copyAab(config, selected),
        await service.copyWeb(config, selected),
        await service.copyScriptsAndTool(config, selected),
        await service.copyStoreListing(config, selected),
        await service.copyJsonFiles(config, selected),
        await service.copyPlayStoreIconsToWeb(config, selected),
        await service.cleanFolders(config, selected),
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
      expect(read('demo/web/512x512.png'), 'icon');
      expect(read('other/web/index.html'), '<html2>');
      expect(has('other/web/512x512.png'), isFalse);

      // Icon is also written into the source web build.
      expect(
        File(p.join(base, 'demo', 'build', 'web', '512x512.png'))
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

      final result = await service.cleanFolders(config, <String>[
        'empty',
        'keep',
      ]);

      // The nested empty folder and the now-empty project folder are removed.
      expect(result, 'Removed 2 empty folder(s).');
      expect(Directory(p.join(dest, 'empty')).existsSync(), isFalse);
      expect(Directory(p.join(dest, 'empty', 'nested')).existsSync(), isFalse);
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
      await service.copyWindows(missing, <String>['demo']),
      'No .exe or .msix files found.',
    );
    expect(
      await service.copyWeb(missing, <String>['demo']),
      'No web files found.',
    );
    expect(
      await service.copyPlayStoreIconsToWeb(missing, <String>['demo']),
      'No matching Play Store icons and web folders found.',
    );
  });

  test(
    'only selected folders are processed, unselected are left untouched',
    () async {
      const selected = <String>['demo'];
      await service.createProjectFolders(config, selected);
      await service.copyWindows(config, selected);
      await service.copyApk(config, selected);
      await service.copyWeb(config, selected);
      await service.copyPlayStoreIconsToWeb(config, selected);

      bool has(String relative) => File(p.join(dest, relative)).existsSync();
      expect(has('demo/app-release.apk'), isTrue);
      expect(has('demo/web/index.html'), isTrue);
      expect(has('demo/web/512x512.png'), isTrue);
      // `other` was not selected: nothing is created or copied for it.
      expect(Directory(p.join(dest, 'other')).existsSync(), isFalse);
      expect(has('other/app-release.apk'), isFalse);
      expect(has('other/web/512x512.png'), isFalse);
    },
  );

  test(
    'icon copy uses the configured suffix, source, name and folders',
    () async {
      writeFile(p.join(base, 'demo-incons', 'icons', 'icon.png'), 'custom');
      final custom = config.copyWith(
        iconFolderSuffix: '-incons',
        iconSource: r'\icons\icon.png',
        iconFileName: 'icon.png',
        iconWebSource: r'\assets',
        iconWebTarget: r'\web\assets',
      );

      final result = await service.copyPlayStoreIconsToWeb(custom, <String>[
        'demo',
      ]);

      expect(result, 'Copied 1 Play Store icon(s) to web folder(s).');
      expect(
        File(p.join(dest, 'demo', 'web', 'assets', 'icon.png'))
            .readAsStringSync(),
        'custom',
      );
      expect(
        File(p.join(base, 'demo', 'build', 'web', 'assets', 'icon.png'))
            .readAsStringSync(),
        'custom',
      );
      expect(
        File(p.join(dest, 'demo', 'web', '512x512.png')).existsSync(),
        isFalse,
      );
    },
  );

  test('empty selection is a no-op', () async {
    expect(
      await service.copyApk(config, const <String>[]),
      'No selected folders to process.',
    );
    expect(
      await service.copyPlayStoreIconsToWeb(config, const <String>[]),
      'No selected folders to process.',
    );
    expect(
      await service.cleanFolders(config, const <String>[]),
      'No selected folders to process.',
    );
    expect(Directory(dest).existsSync(), isFalse);
  });
}
