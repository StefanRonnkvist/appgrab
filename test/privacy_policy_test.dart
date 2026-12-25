import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:appgrab/app/app_metadata.dart';
import 'package:appgrab/main.dart';
import 'package:appgrab/storage/directory_storage.dart';
import 'package:appgrab/widgets/privacy_policy_tab.dart';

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
  Future<void> copyFile(String sourcePath, String targetPath) async {}
  @override
  Future<void> deleteEmptyFolder(String path) async {}
  @override
  Future<void> createDirectory(String path) async {}
}

void main() {
  group('Privacy Policy tab', () {
    test('policy text carries all sections', () {
      final headings = privacyPolicySections.map((s) => s.$1).toList();
      expect(headings, <String>[
        'Information Collection',
        'Data Storage',
        'Internet Access',
        'Third-Party Services',
        'Warranty Disclaimer',
        'Policy Changes',
      ]);
    });

    test('app metadata names the app identity', () {
      expect(appDeveloper, 'Stefan Ronnkvist');
      expect(appPackageName, 'com.stefanronnkvist.free.appgrab');
      expect(appVersion, matches(RegExp(r'^\d+\.\d+\.\d+$')));
      expect(resolveBuildDate(), matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
    });

    testWidgets(
      'Privacy Policy tab opens the in-app dialog and keeps the tab',
      (WidgetTester tester) async {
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

        final tabController = DefaultTabController.of(
          tester.element(find.byType(TabBar)),
        );
        // Move to another tab first so the Privacy Policy tap must restore that
        // tab rather than the initial one.
        await tester.tap(find.text('Help'));
        await tester.pumpAndSettle();
        expect(tabController.index, 1);

        expect(find.text('Privacy Policy'), findsOneWidget);
        await tester.tap(find.text('Privacy Policy'));
        await tester.pumpAndSettle();

        // The tab bar label plus the dialog header.
        expect(find.text('Privacy Policy'), findsNWidgets(2));
        expect(tabController.index, 1);
        for (final (heading, _) in privacyPolicySections) {
          expect(find.text(heading), findsOneWidget);
        }
        expect(find.text('Programmer'), findsOneWidget);
        expect(find.text(appDeveloper), findsOneWidget);
        expect(find.text('Package name'), findsOneWidget);
        expect(find.text(appPackageName), findsOneWidget);
        expect(find.text('Version'), findsOneWidget);
        expect(find.text(appVersion), findsOneWidget);
        expect(find.text('Date updated'), findsOneWidget);
        expect(find.text(resolveBuildDate()), findsOneWidget);

        await tester.tap(find.byTooltip('Close and return to the app'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Close and return to the app'), findsNothing);
        expect(find.text('Privacy Policy'), findsOneWidget);
        expect(tabController.index, 1);
      },
    );
  });
}
