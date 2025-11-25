import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FeatureFlags {
  static bool claudeHaikuEnabledGlobal = false;
  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final snapshot = await FirebaseDatabase.instance
          .ref('features/claude_haiku_enabled')
          .get();
      claudeHaikuEnabledGlobal = snapshot.value == true;
    } catch (_) {
      claudeHaikuEnabledGlobal = false;
    }
  }

  static Future<bool> isUserClaudeEnabled() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    try {
      final snap = await FirebaseDatabase.instance
          .ref('users/${user.uid}/aiSettings/claudeEnabled')
          .get();
      return snap.value == true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> setUserClaudeEnabled(bool enabled) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await FirebaseDatabase.instance
        .ref('users/${user.uid}/aiSettings/claudeEnabled')
        .set(enabled);
  }
}
