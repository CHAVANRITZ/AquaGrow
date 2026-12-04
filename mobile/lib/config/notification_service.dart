import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../config/api_config.dart';

// Background me aane wale notification ke liye - top level hona zaroori hai
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Permission mango
    await _messaging.requestPermission(alert: true, badge: true, sound: true);

    // Foreground me notification dikhane ke liye channel
    const androidChannel = AndroidNotificationChannel(
      'aquagrow_alerts',
      'AquaGrow Alerts',
      importance: Importance.high,
    );
    await _local
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);

    // FIX: settings: parameter required in latest flutter_local_notifications
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );

    // Foreground notification
    FirebaseMessaging.onMessage.listen((message) {
      final n = message.notification;
      if (n != null) {
        _local.show(
          id: n.hashCode,
          title: n.title,
          body: n.body,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'aquagrow_alerts',
              'AquaGrow Alerts',
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
        );
      }
    });

    // Token nikalo aur backend ko bhejo
    final token = await _messaging.getToken();
    print('🔥 FCM TOKEN: $token');
    if (token != null) await sendTokenToBackend(token);

    // Token refresh ho to dobara bhejo
    _messaging.onTokenRefresh.listen(sendTokenToBackend);
  }

  static Future<void> sendTokenToBackend(String token) async {
    try {
      final res = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/notifications/register-token'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'deviceId': ApiConfig.deviceId,
          'fcmToken': token,
          'platform': 'android',
        }),
      );
      print('✅ FCM Token sent: ${res.body}');
    } catch (e) {
      print('❌ Token send failed: $e');
    }
  }
}