import 'dart:io';

import 'package:permission_handler/permission_handler.dart';

class NotificationPermission {
  /// Check and request notification permission where required.
  /// Returns true if permission is granted or not required on the platform.
  static Future<bool> checkAndRequest() async {
    try {
      // On Android, Permission.notification corresponds to POST_NOTIFICATIONS (API 33+).
      // On iOS, it maps to notification permission.
      final status = await Permission.notification.status;
      if (status.isGranted) return true;

      // If permanently denied, open app settings to let user enable it manually
      if (status.isPermanentlyDenied) {
        print(
            '🔐 Notification permission permanently denied — opening app settings');
        await launchAppSettings();
        return false;
      }

      final result = await Permission.notification.request();

      if (result.isGranted) return true;

      if (result.isPermanentlyDenied) {
        print(
            '🔐 Permission permanently denied after request — opening app settings');
        await launchAppSettings();
      }

      return result.isGranted;
    } catch (e) {
      // If permission_handler isn't supported on the platform, assume allowed.
      print('⚠️ Notification permission check failed: $e');
      return true;
    }
  }

  /// Convenience wrapper to open app settings.
  static Future<bool> launchAppSettings() async {
    try {
      return await openAppSettings();
    } catch (e) {
      print('⚠️ Could not open app settings: $e');
      return false;
    }
  }
}
