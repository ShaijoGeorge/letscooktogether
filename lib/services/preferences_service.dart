import 'package:shared_preferences/shared_preferences.dart';

/// Persists lightweight user preferences locally via SharedPreferences.
class PreferencesService {
  static const String _seenTutorialKey = 'seenTutorial';

  Future<bool> hasSeenTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_seenTutorialKey) ?? false;
  }

  Future<void> markTutorialSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_seenTutorialKey, true);
  }
}
