import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'controllers/app_grab_controller.dart';
import 'pages/app_page.dart';
import 'pages/help_page.dart';
import 'pages/information_page.dart';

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

/// Top-level shell with the App / Help / Information tabs and Settings button.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const AppPage(),
      const HelpPage(),
      const InformationPage(),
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
      body: IndexedStack(index: _tabIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (index) => setState(() => _tabIndex = index),
        destinations: const <NavigationDestination>[
          NavigationDestination(icon: Icon(Icons.apps), label: 'App'),
          NavigationDestination(icon: Icon(Icons.help_outline), label: 'Help'),
          NavigationDestination(
            icon: Icon(Icons.info_outline),
            label: 'Information',
          ),
        ],
      ),
    );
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
