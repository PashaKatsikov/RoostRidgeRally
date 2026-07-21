import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

/// Reads the cold-start push destination that SceneDelegate stashed into
/// UserDefaults. The key MUST match `SceneDelegate.launchLinkKey`
/// (`flutter.rrr_launch_route`, with the `flutter.` prefix on the Swift side).
class LaunchLinkReader {
  static const String _dartKey = 'rrr_launch_route';

  static Future<String?> consume() async {
    if (!Platform.isIOS) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.getString(_dartKey)?.trim();
      if (value == null || value.isEmpty) return null;
      await prefs.remove(_dartKey);
      return value;
    } catch (_) {
      return null;
    }
  }
}
