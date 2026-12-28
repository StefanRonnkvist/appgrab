import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'controllers/app_grab_controller.dart';
import 'pages/app_page.dart';
import 'pages/help_page.dart';
import 'pages/information_page.dart';
import 'widgets/privacy_policy_tab.dart';

/// App title shown in the window bar and help text.
const String appTitle = 'App Grab';

/// Root widget: owns the controller, the app theme, and the tab shell.
class AppGrabRoot extends StatefulWidget {
  const AppGrabRoot({super.key});

  @override
  State<AppGrabRoot> createState() => _AppGrabRootState();
}

class _AppGrabRootState extends State<AppGrabRoot> {
  late final AppGrabController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AppGrabController();
    _controller.initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ThemeData buildTheme(Brightness brightness) {
      return ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0175C2),
          brightness: brightness,
        ),
        useMaterial3: true,
      );
    }

    return AppGrabControllerScope(
      controller: _controller,
      child: MaterialApp(
        title: appTitle,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        home: const HomeShell(),
      ),
    );
  }
}

/// Top-level shell with the App / Help / Information / Privacy tabs and a
/// Settings button.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell>
    with SingleTickerProviderStateMixin {
  /// Stable identifiers used by tests and the documentation audit. Each is a
  /// [NavigationDestination] whose label is the tab name.
  static const String _appTab = 'Tab:App';
  static const String _helpTab = 'Tab:Help';
  static const String _informationTab = 'Tab:Information';
  static const String _privacyTab = 'Tab:Privacy Policy';

  /// Tab identifiers in display order. The last index (Privacy Policy) is an
  /// action, not a page: its tap opens the in-app policy dialog instead of
  /// switching to a page (its TabBarView child is an empty placeholder).
  static const List<String> _tabKeys = <String>[
    _appTab,
    _helpTab,
    _informationTab,
    _privacyTab,
  ];

  static const int _privacyTabIndex = 3;

  late final TabController _tabController = TabController(
    length: _tabKeys.length,
    vsync: this,
  );

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const AppPage(),
      const HelpPage(),
      const InformationPage(),
      const SizedBox.shrink(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text(appTitle),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: () => _showSettingsDialog(context),
              icon: const Icon(Icons.settings),
              label: const Text('Settings'),
            ),
          ),
        ],
      ),
      // Swiping between tabs is disabled; tabs change only via the
      // NavigationBar.
      body: TabBarView(
        controller: _tabController,
        physics: const NeverScrollableScrollPhysics(),
        children: pages,
      ),
      bottomNavigationBar: AnimatedBuilder(
        animation: _tabController,
        builder: (BuildContext context, Widget? child) {
          return NavigationBar(
            selectedIndex: _tabController.index,
            onDestinationSelected: _onTabTapped,
            destinations: const <Widget>[
              NavigationDestination(
                key: ValueKey<String>(_appTab),
                icon: Icon(Icons.playlist_add_check),
                label: 'App',
              ),
              NavigationDestination(
                key: ValueKey<String>(_helpTab),
                icon: Icon(Icons.help_outline),
                label: 'Help',
              ),
              NavigationDestination(
                key: ValueKey<String>(_informationTab),
                icon: Icon(Icons.info_outline),
                label: 'Information',
              ),
              NavigationDestination(
                key: ValueKey<String>(_privacyTab),
                icon: Icon(Icons.privacy_tip_outlined),
                label: 'Privacy Policy',
              ),
            ],
          );
        },
      ),
    );
  }

  void _onTabTapped(int index) {
    if (index == _privacyTabIndex) {
      // Privacy Policy is an action, not a page: keep the current tab and
      // open the policy dialog over it.
      _openPrivacyPolicy();
      return;
    }
    _tabController.index = index;
  }

  void _openPrivacyPolicy() {
    showPrivacyPolicy(context);
  }

  Future<void> _showSettingsDialog(BuildContext context) async {
    final controller = AppGrabControllerScope.of(context);
    await controller.editSettings(context);
  }
}

/// Provides the [AppGrabController] to the widget tree.
class AppGrabControllerScope extends InheritedNotifier<AppGrabController> {
  const AppGrabControllerScope({
    super.key,
    required AppGrabController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppGrabController of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AppGrabControllerScope>();
    assert(scope != null, 'AppGrabControllerScope was not found.');
    return scope!.notifier!;
  }
}
