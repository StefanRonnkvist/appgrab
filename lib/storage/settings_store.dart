import 'package:shared_preferences/shared_preferences.dart';

import '../app_grab_config.dart';

class SettingsStore {
  const SettingsStore();

  Future<AppGrabConfig> load() async {
    final prefs = await SharedPreferences.getInstance();
    final values = <String, String>{
      for (final key in AppGrabConfig.defaults.toPreferencesMap().keys)
        key: prefs.getString(key) ?? '',
    };
    return AppGrabConfig.fromPreferencesMap(values);
  }

  Future<void> save(AppGrabConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    final values = config.toPreferencesMap();
    for (final entry in values.entries) {
      await prefs.setString(entry.key, entry.value);
    }
  }
}
