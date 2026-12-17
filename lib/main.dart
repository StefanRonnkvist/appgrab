import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'app_grab_app.dart';
import 'services/app_data_reporter.dart';

export 'app_grab_app.dart';
export 'app_grab_config.dart';
export 'controllers/app_grab_controller.dart';
export 'pages/app_page.dart';
export 'pages/help_page.dart';
export 'pages/information_page.dart';
export 'storage/settings_store.dart';
export 'widgets/info_cards.dart';
export 'widgets/settings_dialog.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(postAppData());
  runApp(const AppGrabRoot());
}
