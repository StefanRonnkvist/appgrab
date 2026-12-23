import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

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

/// Top-level shell with the App / Help / Information / Privacy tabs and a
/// Settings button.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  /// Tab labels in display order. The index of 'Privacy' opens the policy
  /// instead of switching to a page (its TabBarView child is an empty
  /// placeholder).
  static const List<String> _tabLabels = <String>[
    'App',
    'Help',
    'Information',
    'Privacy',
  ];

  static final int _privacyTabIndex = _tabLabels.indexOf('Privacy');

  static final Uri _privacyPolicyUri = Uri.parse(
    'https://stefanronnkvist.com/appgrab_privacy.html',
  );

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const AppPage(),
      const HelpPage(),
      const InformationPage(),
      const SizedBox.shrink(),
    ];
    return DefaultTabController(
      length: _tabLabels.length,
      child: Scaffold(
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
          bottom: PreferredSize(
            // AppBar.bottom needs a PreferredSizeWidget; a Builder returns a
            // plain Widget. TabBar is kTextTabBarHeight tall for text tabs.
            preferredSize: const Size.fromHeight(kTextTabBarHeight),
            child: Builder(
              builder: (BuildContext context) {
                final controller = DefaultTabController.of(context);
                return TabBar(
                  onTap: (int i) => _onTabTapped(i, controller),
                  tabs: _tabLabels
                      .map((String label) => Tab(text: label))
                      .toList(growable: false),
                );
              },
            ),
          ),
        ),
        // Swiping between tabs is disabled; tabs change only via the TabBar.
        body: TabBarView(
          physics: const NeverScrollableScrollPhysics(),
          children: pages,
        ),
      ),
    );
  }

  Future<void> _openPrivacyPolicy() async {
    try {
      final launched = await launchUrl(
        _privacyPolicyUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        _showPrivacyError('Could not open the privacy policy.');
      }
    } catch (error) {
      _showPrivacyError('Could not open the privacy policy: $error');
    }
  }

  void _showPrivacyError(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _onTabTapped(int index, TabController controller) {
    if (index == _privacyTabIndex) {
      // Privacy is an action, not a page: switch back to the current tab and
      // open the policy in the external browser. The TabBar already called
      // animateTo(index) before onTap, so restore the previous tab.
      controller.index = controller.previousIndex;
      _openPrivacyPolicy();
    }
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
