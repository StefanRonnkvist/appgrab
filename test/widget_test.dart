import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:appgrab/main.dart';
import 'package:appgrab/storage/directory_storage.dart';
import 'package:appgrab/storage/settings_store.dart';

class _FakeStorage implements DirectoryStorage {
  @override
  Future<bool> exists(String path) async => false;
  @override
  Future<List<String>> listImmediateSubfolders(String path) async =>
      const <String>[];
  @override
  Future<List<String>> listAllSubfolders(String path) async => const <String>[];
  @override
  Future<List<String>> listFilesRecursive(String path) async =>
      const <String>[];
  @override
  Future<List<String>> listDirectFiles(String path) async => const <String>[];
  @override
  Future<String> readText(String path) async => '';
  @override
  Future<void> writeText(String path, String contents) async {}
  @override
  Future<void> copyFile(String sourcePath, String targetPath) async {}
  @override
  Future<bool> deleteFileIfEmpty(String path) async => false;
  @override
  Future<void> deleteFile(String path) async {}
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
  });
}
