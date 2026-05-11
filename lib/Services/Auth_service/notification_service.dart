import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../Models/subscrptions/notification_model.dart';
import 'Apiclient.dart';

class NotificationService {
  static Future<bool> markSingleNotificationRead(String notifId) async {
    if (notifId.isEmpty) {
      // debugPrint("❌ Invalid notifId");
      return false;
    }

    final endpoint = "api/user/$notifId/read";

    try {
      // debugPrint("📤 PUT request → $endpoint");

      final response = await ApiClient.put(
        endpoint,
        {}, // empty body
        service: "notification",
      );

      // debugPrint("📥 Response: ${response.statusCode} → ${response.body}");

      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 204) {
        return true;
      } else {
        throw Exception(
          "Failed to mark notification read → ${response.statusCode}",
        );
      }
    } catch (e) {
      // debugPrint("❌ Exception in markSingleNotificationRead: $e");
      return false;
    }
  }

  static Future<bool> deleteNotification(String id) async {
    final endpoint = "api/user/$id";

    try {
      final response = await ApiClient.delete(
        endpoint,
        service: "notification",
      );

      // debugPrint("📩 Status Code → ${response.statusCode}");

      // ✅ Treat both 200 and 204 as success (204 = No Content = successful deletion)
      if (response.statusCode == 200 || response.statusCode == 204) {
        // debugPrint("✅ Notification deleted successfully (ID: $id)");
        return true;
      } else {
        // debugPrint("❌ Failed to delete notification → ${response.statusCode}");
        // debugPrint("📦 Response → ${response.body}");
        return false;
      }
    } catch (e) {
      // debugPrint("💥 Error deleting notification: $e");
      return false;
    }
  }

  static Future<bool> markAllNotificationsRead() async {
    final prefs = await SharedPreferences.getInstance();
    final int userId = prefs.getInt('userId') ?? 0;

    if (userId == 0) {
      // debugPrint("❌ No userId found in SharedPreferences");
      return false;
    }

    final endpoint =
        "api/user/$userId/mark-all-read"; // relative endpoint (ApiClient adds base URL)

    try {
      // debugPrint("📤 PUT request → $endpoint");

      final response = await ApiClient.put(
        endpoint,
        {}, // empty body
        service: "notification",
      );

      // debugPrint("📥 Response: ${response.statusCode} → ${response.body}");

      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 204) {
        return true;
      } else {
        throw Exception(
          "Failed to mark all notifications read → ${response.statusCode}",
        );
      }
    } catch (e) {
      // debugPrint("❌ Exception in markAllNotificationsRead: $e");
      return false;
    }
  }

  static Future<List<NotificationModel>> fetchNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final int userId = prefs.getInt('userId') ?? 0;

    final endpoint = "api/user/$userId";

    try {
      final response = await ApiClient.get(endpoint, service: "notification");

      debugPrint("📩 Response → ${response.statusCode}");

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        debugPrint("✅ Notifications fetched: ${data.length}");
        return data.map((e) => NotificationModel.fromJson(e)).toList();
      } else {
        debugPrint("❌ Failed → ${response.statusCode} : ${response.body}");
        return [];
      }
    } catch (e) {
      debugPrint("💥 Error fetching notifications: $e");
      return [];
    }
  }

  static Future<bool> deleteallNotification() async {
    final prefs = await SharedPreferences.getInstance();
    final int userId = prefs.getInt('userId') ?? 0;
    final endpoint = "api/user/all/$userId";

    try {
      final response = await ApiClient.delete(
        endpoint,
        service: "notification",
      );

      // debugPrint("📩 Status Code → ${response.statusCode}");

      // ✅ Treat both 200 and 204 as success (204 = No Content = successful deletion)
      if (response.statusCode == 200 || response.statusCode == 204) {
        // debugPrint("✅ Notification deleted successfully (ID: $id)");
        return true;
      } else {
        // debugPrint("❌ Failed to delete notification → ${response.statusCode}");
        // debugPrint("📦 Response → ${response.body}");
        return false;
      }
    } catch (e) {
      // debugPrint("💥 Error deleting notification: $e");
      return false;
    }
  }

  static Future<int> fetchUnreadNotificationCount() async {
    final prefs = await SharedPreferences.getInstance();
    final int userId = prefs.getInt('userId') ?? 0;
    final String endpoint = "api/user/$userId/unread-count";

    try {
      final response = await ApiClient.get(endpoint, service: "notification");
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data is Map ? (data['count'] ?? 0) : (data as int);
      } else {
        // debugPrint("⚠️ Failed to fetch count: ${response.statusCode}");
        return 0;
      }
    } catch (e) {
      // debugPrint("❌ Error fetching unread count: $e");
      return 0;
    }
  }

  static Future<void> registerFcmToken(String token) async {
    if (kDebugMode) {
      print("🔔 ===== FCM TOKEN REGISTRATION START =====");
    }

    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt('userId');
    final customerId = prefs.getString("customerId");

    if (kDebugMode) {
      print("👤 Retrieved userId from SharedPreferences: $userId");
      print("📱 FCM Token: $token");
    }

    if (userId == null) {
      if (kDebugMode) {
        print("⚠️ userId is NULL. Skipping FCM token registration.");
        print("🔔 ===== FCM TOKEN REGISTRATION END =====");
      }
      return;
    }

    String deviceType;

    if (Platform.isAndroid) {
      deviceType = "ANDROID";
    } else if (Platform.isIOS) {
      deviceType = "IOS";
    } else {
      deviceType = "UNKNOWN";
    }

    final body = {
      "userId": userId,
      "customerId": customerId,
      "fcmToken": token,
      "deviceType": deviceType,
    };

    if (kDebugMode) {
      print("🌍 Endpoint: api/user/register-token");
      print("🛎 Service: notification");
      print("📦 Request Body: ${jsonEncode(body)}");
    }

    try {
      final response = await ApiClient.post(
        "api/user/register-token",
        body,
        service: "notification",
      );

      if (kDebugMode) {
        print("📡 Response Status Code: ${response.statusCode}");
        print("📡 Response Body: ${response.body}");
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (kDebugMode) {
          print("✅ FCM Token Registered Successfully");
        }
      } else {
        if (kDebugMode) {
          print("❌ Failed to register FCM token");
        }
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print("🚨 FCM Token Registration ERROR: $e");
        print("🧵 StackTrace: $stackTrace");
      }
    }

    if (kDebugMode) {
      print("🔔 ===== FCM TOKEN REGISTRATION END =====");
    }
  }
}
