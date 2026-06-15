import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Background message: ${message.notification?.title}');
}

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static GoRouter? _router;

  static Future<void> initialize({GoRouter? router}) async {
    _router = router;
    try {
      await _messaging.requestPermission(
        alert: true, badge: true, sound: true,
      );

      if (!kIsWeb) {
        try {
          String? apnsToken;
          for (int i = 0; i < 5; i++) {
            apnsToken = await _messaging.getAPNSToken();
            if (apnsToken != null) break;
            await Future.delayed(const Duration(seconds: 2));
          }
          if (apnsToken != null) {
            final token = await _messaging.getToken();
            debugPrint('FCM Token: $token');
            if (token != null) await _saveToken(token);
          } else {
            debugPrint('APNS token not available - skipping FCM token');
          }
        } catch (e) {
          debugPrint('FCM token error: $e');
        }
      } else {
        try {
          final token = await _messaging.getToken(
            vapidKey: 'BK5z8Q5z8Q5z8Q5z8Q5z8Q5z8Q5z8Q5z8Q5z8Q5z8Q5',
          );
          if (token != null) await _saveToken(token);
        } catch (e) {
          debugPrint('FCM web token error: $e');
        }
      }

      FirebaseMessaging.onMessage.listen((message) {
        debugPrint('Foreground message: ${message.notification?.title}');
      });

      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        debugPrint('Notification tapped (background)');
        _router?.go('/notifications');
      });

      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        debugPrint('Notification tapped (terminated)');
        await Future.delayed(const Duration(seconds: 1));
        _router?.go('/notifications');
      }

    } catch (e) {
      debugPrint('Notification init error: $e');
    }
  }

  static Future<void> _saveToken(String token) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({'fcmToken': token});
    } catch (e) {
      debugPrint('Save token error: $e');
    }
  }

  static Future<void> subscribeToTopic(String topic) async {
    try {
      await _messaging.subscribeToTopic(topic);
    } catch (e) {
      debugPrint('Subscribe error: $e');
    }
  }
}
