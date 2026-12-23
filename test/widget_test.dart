import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import 'package:appgrab/main.dart';
import 'package:appgrab/storage/directory_storage.dart';

class _FakeUrlLauncher extends UrlLauncherPlatform {
  final List<String> launchedUrls = <String>[];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> canLaunch(String url) async => true;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    launchedUrls.add(url);
    return true;
  }
}

class _FakeStorage implements DirectoryStorage {
  _FakeStorage([this.folders = const <String>[]]);

  final List<String> folders;

  @override
  Future<bool> exists(String path) async => false;
  @override
  Future<List<String>> listImmediateSubfolders(String path) async => folders;
  @override
  Future<List<String>> listAllSubfolders(String path) async => const <String>[];
  @override
  Future<List<String>> listFilesRecursive(String path) async =>
      const <String>[];
  @override
  Future<List<String>> listDirectFiles(String path) async => const <String>[];
  @override
  Future<void> copyFile(String sourcePath, String targetPath) async {}
  @override
  Future<void> deleteEmptyFolder(String path) async {}
  @override
  Future<void> createDirectory(String path) async {}
}

void main() {
  testWidgets('App Grab starts and shows the main sections', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final controller = AppGrabController(
      settingsStore: const SettingsStore(),
      storage: _FakeStorage(),
    );
    await tester.runAsync(controller.initialize);
    await tester.pumpWidget(
      AppGrabControllerScope(
        controller: controller,
        child: const MaterialApp(home: HomeShell()),
      ),
    );
    await tester.pump();

    expect(find.text('App Grab'), findsOneWidget);
    expect(find.text('Purpose'), findsOneWidget);
    expect(find.text('Automatic'), findsOneWidget);
    expect(find.text('Manual'), findsOneWidget);
    expect(find.text('Help'), findsOneWidget);
    expect(find.text('Information'), findsOneWidget);
    expect(find.text('Privacy'), findsOneWidget);
  });

  testWidgets('Privacy tab opens the policy and keeps the current tab', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final previousLauncher = UrlLauncherPlatform.instance;
    final fakeLauncher = _FakeUrlLauncher();
    UrlLauncherPlatform.instance = fakeLauncher;
    addTearDown(() => UrlLauncherPlatform.instance = previousLauncher);
    final controller = AppGrabController(
      settingsStore: const SettingsStore(),
      storage: _FakeStorage(),
    );
    await tester.runAsync(controller.initialize);
    await tester.pumpWidget(
      AppGrabControllerScope(
        controller: controller,
        child: const MaterialApp(home: HomeShell()),
      ),
    );
    await tester.pump();

    final tabController = DefaultTabController.of(
      tester.element(find.byType(TabBar)),
    );
    expect(tabController.index, 0);

    // Move to another tab first so the Privacy tap must restore that tab
    // rather than the initial one.
    await tester.tap(find.text('Help'));
    await tester.pumpAndSettle();
    expect(tabController.index, 1);

    await tester.tap(find.text('Privacy'));
    await tester.pumpAndSettle();

    expect(fakeLauncher.launchedUrls, <String>[
      'https://stefanronnkvist.com/appgrab_privacy.html',
    ]);
    expect(tabController.index, 1);
  });

  testWidgets('project filter limits the visible folders', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{
      'projectFilter': 'app',
    });
    final controller = AppGrabController(
      settingsStore: const SettingsStore(),
      storage: _FakeStorage(<String>['appgrab', 'other', 'myapp']),
    );
    await tester.runAsync(controller.initialize);

    expect(controller.folders, <String>['appgrab', 'other', 'myapp']);
    expect(controller.visibleFolders, <String>['appgrab', 'myapp']);
    controller.selectAll();
    expect(controller.selectedFolders, <String>{'appgrab', 'myapp'});
  });

  testWidgets('manual steps are listed and require a selection', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final controller = AppGrabController(
      settingsStore: const SettingsStore(),
      storage: _FakeStorage(<String>['appgrab', 'other']),
    );
    await tester.runAsync(controller.initialize);

    final labels = controller.manualSteps.map((step) => step.label).toList();
    expect(labels, contains('Copy Android APK'));
    expect(labels, contains('Clean Folders'));
    // Create Project Folders is shown last in Manual; Automatic runs it first.
    expect(labels.last, 'Create Project Folders');
    expect(labels.length, 10);

    // With nothing selected, a manual run reports the missing selection
    // instead of processing unselected folders.
    await controller.runManual('Copy Android APK');
    expect(controller.status, 'No selected folders to process.');
    expect(controller.orderedSelection(), isEmpty);
  });
}
