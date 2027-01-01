import 'package:flutter_test/flutter_test.dart';

import 'package:appgrab/app_grab_config.dart';

void main() {
  test('config persists and restores all paths', () {
    const config = AppGrabConfig(
      baseFolder: r'G:\Projects',
      destinationFolder: r'G:\Release',
      scriptsOutput: r'\my_scripts',
      toolOutput: r'\my_tool',
      storeListingOutput: r'\listing',
      projectFilter: 'app, other',
    );

    final restored = AppGrabConfig.fromPreferencesMap(
      config.toPreferencesMap(),
    );

    expect(restored.baseFolder, config.baseFolder);
    expect(restored.destinationFolder, config.destinationFolder);
    expect(restored.windowsOutput, AppGrabConfig.defaultWindowsOutput);
    expect(restored.apkOutput, AppGrabConfig.defaultApkOutput);
    expect(restored.aabOutput, AppGrabConfig.defaultAabOutput);
    expect(restored.webOutput, AppGrabConfig.defaultWebOutput);
    expect(restored.vscodeOutput, AppGrabConfig.defaultVscodeOutput);
    expect(restored.scriptsOutput, r'\my_scripts');
    expect(restored.toolOutput, r'\my_tool');
    expect(restored.storeListingOutput, r'\listing');
    expect(restored.projectFilter, 'app, other');
  });

  test('only base and destination are required; outputs default', () {
    const config = AppGrabConfig(
      baseFolder: r'G:\Projects',
      destinationFolder: r'G:\Release',
    );
    expect(config.windowsOutput, AppGrabConfig.defaultWindowsOutput);
    expect(config.apkOutput, AppGrabConfig.defaultApkOutput);
    expect(config.aabOutput, AppGrabConfig.defaultAabOutput);
    expect(config.webOutput, AppGrabConfig.defaultWebOutput);
    expect(config.vscodeOutput, AppGrabConfig.defaultVscodeOutput);
    expect(config.scriptsOutput, AppGrabConfig.defaultScriptsOutput);
    expect(config.toolOutput, AppGrabConfig.defaultToolOutput);
    expect(
      config.storeListingOutput,
      AppGrabConfig.defaultStoreListingOutput,
    );
    expect(config.projectFilter, '');
  });

  test('old prefs without output keys still use defaults', () {
    final restored = AppGrabConfig.fromPreferencesMap(<String, String>{
      'baseFolder': r'G:\Projects',
      'destinationFolder': r'G:\Release',
      'windowsOutput': r'\build\windows\x64\runner\Release',
    });
    expect(restored.windowsOutput, AppGrabConfig.defaultWindowsOutput);
    expect(restored.apkOutput, AppGrabConfig.defaultApkOutput);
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

  test('old prefs without folder keys use folder defaults', () {
    final restored = AppGrabConfig.fromPreferencesMap(<String, String>{
      'baseFolder': r'G:\Projects',
      'destinationFolder': r'G:\Release',
    });
    expect(restored.scriptsOutput, r'\scripts');
    expect(restored.toolOutput, r'\tool');
    expect(restored.storeListingOutput, r'\store_listing');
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
