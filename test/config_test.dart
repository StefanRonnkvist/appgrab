import 'package:flutter_test/flutter_test.dart';

import 'package:appgrab/app_grab_config.dart';

void main() {
  test('config persists and restores all paths', () {
    const config = AppGrabConfig(
      baseFolder: r'G:\Projects',
      destinationFolder: r'G:\Release',
      windowsOutput: r'\build\windows\x64\runner\Release',
      apkOutput: r'\build\app\outputs\apk\release\app-release.apk',
      aabOutput: r'\build\app\outputs\bundle\release\app-release.aab',
      webOutput: r'\build\web',
      vscodeOutput: r'\.vscode',
    );

    final restored = AppGrabConfig.fromPreferencesMap(
      config.toPreferencesMap(),
    );

    expect(restored.baseFolder, config.baseFolder);
    expect(restored.destinationFolder, config.destinationFolder);
    expect(restored.windowsOutput, config.windowsOutput);
    expect(restored.apkOutput, config.apkOutput);
    expect(restored.aabOutput, config.aabOutput);
    expect(restored.webOutput, config.webOutput);
    expect(restored.vscodeOutput, config.vscodeOutput);
  });

  test('missing values fall back to defaults', () {
    final restored = AppGrabConfig.fromPreferencesMap(<String, String>{});

    expect(restored.baseFolder, AppGrabConfig.defaults.baseFolder);
    expect(
      restored.destinationFolder,
      AppGrabConfig.defaults.destinationFolder,
    );
    expect(restored.apkOutput, AppGrabConfig.defaultApkOutput);
    expect(restored.aabOutput, AppGrabConfig.defaultAabOutput);
  });

  test('project filter matches names case-insensitively by any term', () {
    expect(projectFilterTerms('  '), isEmpty);
    expect(projectFilterTerms('MyApp, other'), <String>['myapp', 'other']);
    expect(matchesProjectFilter('appgrab', ''), isTrue);
    expect(matchesProjectFilter('appgrab', 'app'), isTrue);
    expect(matchesProjectFilter('AppGrab', 'APP'), isTrue);
    expect(matchesProjectFilter('other', 'app, xyz'), isFalse);
    expect(
      applyProjectFilter(<String>['appgrab', 'other', 'myapp'], 'app'),
      <String>['appgrab', 'myapp'],
    );
  });
}
