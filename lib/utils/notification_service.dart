import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import '../data/network/base_api_service.dart';
import '../utils/constants.dart';

import 'app_session.dart';

class NotificationService extends GetxController {
  static NotificationService get to => Get.find();

  FirebaseMessaging get _firebaseMessaging => FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  final RxList<Map<String, dynamic>> notifications = <Map<String, dynamic>>[].obs;
  final RxBool isLoading = false.obs;

  String? _currentToken;

  Future<void> init() async {
    if (kIsWeb) return; // 🛑 Firebase and notifications disabled on Web
    
    try {
      /// 🔐 Request Permission
      await _firebaseMessaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      // On iOS, check APNs token generation explicitly
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        String? apnsToken;
        for (int i = 0; i < 10; i++) {
          try {
            apnsToken = await _firebaseMessaging.getAPNSToken();
            if (apnsToken != null) {
              debugPrint("🍎 [APNs Token Generated Successfully]: $apnsToken");
              break;
            }
          } catch (e) {
            debugPrint("⚠️ [APNs Token Check Error]: $e");
          }
          await Future.delayed(const Duration(seconds: 1));
        }
        if (apnsToken == null) {
          debugPrint("❌ [APNs Token]: Still NULL after 10 seconds! Check Xcode Push Notifications capability, Provisioning Profile, and APNs key in Firebase Console (Note: Push notifications do not work on iOS Simulators).");
        }
      }

      // Get FCM Token
      try {
        _currentToken = await _firebaseMessaging.getToken(
          vapidKey: kIsWeb ? "YOUR_PUBLIC_VAPID_KEY" : null, // Optional for web
        );
      } catch (e) {
        debugPrint("⚠️ [FCM getToken Warning]: $e");
      }

      debugPrint("🔍 [FCM Token Raw]: $_currentToken");

      if (_currentToken != null) {
        debugPrint("================================");
        debugPrint("🔥 [FCM TOKEN START]:");
        for (int i = 0; i < _currentToken!.length; i += 800) {
          int end = (i + 800 < _currentToken!.length) ? i + 800 : _currentToken!.length;
          debugPrint(_currentToken!.substring(i, end));
        }
        debugPrint("================================");
      } else {
        debugPrint("⚠️ [FCM Token]: Token returned NULL initially from Firebase.");
      }

      // Always call uploadToken (it will handle token acquisition retry and auth check)
      uploadToken();
    } catch (e) {
      debugPrint("❌ [FCM Error]: $e");
    }

    // Listen for token refresh
    _firebaseMessaging.onTokenRefresh.listen((newToken) {
      _currentToken = newToken;
      debugPrint("================================");
      debugPrint("🔄 [FCM TOKEN REFRESHED START]:");
      for (int i = 0; i < _currentToken!.length; i += 800) {
        int end = (i + 800 < _currentToken!.length) ? i + 800 : _currentToken!.length;
        debugPrint(_currentToken!.substring(i, end));
      }
      debugPrint("================================");
      uploadToken();
    });

    /// 🔔 Initialize Local Notifications (SKIP ON WEB)
    if (!kIsWeb) {
      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const DarwinInitializationSettings iosSettings =
          DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const InitializationSettings initSettings =
          InitializationSettings(android: androidSettings, iOS: iosSettings);

      await _localNotificationsPlugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          // Handle notification click here
        },
      );
    }

    /// 📩 Foreground Messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      _handleMessage(message);
      if (!kIsWeb) {
        _showLocalNotification(message);
      }
    });

    /// 📲 Notification Click (App in background)
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleMessage(message);
    });

    _loadNotifications();
    fetchNotifications(); // Initial fetch from server
  }

  /// 📡 Standardized method to send token to backend with retry & auth check
  Future<void> uploadToken() async {
    // 1. Verify user is logged in
    final String? authToken = AppSession.getToken();
    if (authToken == null || authToken.isEmpty) {
      debugPrint("⚠️ [FCM TOKEN UPLOAD]: User not logged in yet (auth token is null/empty). Skipping token upload until login.");
      return;
    }

    // 2. Retry getting FCM token if null (handling async Firebase/APNs initialization delay)
    if (_currentToken == null) {
      for (int attempt = 1; attempt <= 5; attempt++) {
        try {
          // On iOS, ensure APNs token is available before calling getToken()
          if (defaultTargetPlatform == TargetPlatform.iOS) {
            String? apnsToken;
            for (int i = 0; i < 3; i++) {
              apnsToken = await _firebaseMessaging.getAPNSToken();
              if (apnsToken != null) break;
              await Future.delayed(const Duration(seconds: 1));
            }
            if (apnsToken == null) {
              debugPrint("⚠️ [FCM TOKEN UPLOAD]: APNs token not set yet on attempt $attempt (Are you on iOS Simulator?). Retrying...");
              await Future.delayed(const Duration(seconds: 2));
              continue;
            }
          }

          _currentToken = await _firebaseMessaging.getToken();
          if (_currentToken != null && _currentToken!.isNotEmpty) {
            debugPrint("🔥 [FCM Token Acquired on attempt $attempt]: $_currentToken");
            break;
          }
        } catch (e) {
          debugPrint("⚠️ [FCM Error getting token on attempt $attempt]: $e");
        }
        if (_currentToken == null) {
          await Future.delayed(const Duration(seconds: 2));
        }
      }
    }

    if (_currentToken == null) {
      debugPrint("⚠️ [FCM TOKEN UPLOAD]: Token is still null after retries. (If running on iOS Simulator, APNs tokens are not supported).");
      return;
    }
    
    debugPrint("📡 [FCM TOKEN UPLOAD]: Sending token to server...");
    try {
      final BaseApiService apiService = Get.find<BaseApiService>();
      final response = await apiService.pacthApi(
        AppConstants.updateFcmToken,
        {'fcmToken': _currentToken},
      );
      debugPrint("✅ [FCM TOKEN UPLOAD]: Success -> $response");
    } catch (e) {
      debugPrint("❌ [FCM TOKEN UPLOAD ERROR]: $e");
    }
  }

  /// 📥 Fetch Notifications from Backend
  Future<void> fetchNotifications() async {
    try {
      isLoading.value = true;
      final BaseApiService apiService = Get.find<BaseApiService>();
      final response = await apiService.getApi(AppConstants.getNotifications);
      
      if (response != null && response['success'] == true) {
        final List fetchedList = response['notifications'] ?? [];
        notifications.assignAll(fetchedList.map((e) {
          return {
            'id': e['_id'],
            'title': e['title'],
            'body': e['message'],
            'time': e['sentAt'] ?? e['createdAt'] ?? DateTime.now().toString(),
            'isRead': e['isRead'] ?? false,
            'type': e['type'],
          };
        }).toList());
        _saveNotifications();
      }
    } catch (e) {
      // Error handled silently
    } finally {
      isLoading.value = false;
    }
  }

  /// ✅ Mark Single Notification as Read
  Future<void> markAsRead(int index) async {
    if (index >= notifications.length) return;
    if (notifications[index]['isRead'] == true) return;

    final String? id = notifications[index]['id'];
    if (id == null) {
      notifications[index]['isRead'] = true;
      notifications.refresh();
      _saveNotifications();
      return;
    }

    try {
      final BaseApiService apiService = Get.find<BaseApiService>();
      final response = await apiService.pacthApi(AppConstants.markNotificationRead(id), {});
      
      if (response != null && response['success'] == true) {
        notifications[index]['isRead'] = true;
        notifications.refresh();
        _saveNotifications();
      }
    } catch (e) {
      // Error handled silently
    }
  }

  /// ✅ Mark All Notifications as Read
  Future<void> markAllAsRead() async {
    try {
      final BaseApiService apiService = Get.find<BaseApiService>();
      final response = await apiService.pacthApi(AppConstants.markAllNotificationsRead, {});
      
      if (response != null && response['success'] == true) {
        for (var n in notifications) {
          n['isRead'] = true;
        }
        notifications.refresh();
        _saveNotifications();
      }
    } catch (e) {
      // Error handled silently
    }
  }

  /// ❌ Delete Single Notification
  Future<void> deleteSingleNotification(int index) async {
    if (index >= notifications.length) return;
    
    final String? id = notifications[index]['id'];
    if (id == null) {
      notifications.removeAt(index);
      _saveNotifications();
      return;
    }

    try {
      final BaseApiService apiService = Get.find<BaseApiService>();
      final response = await apiService.deleteApi(AppConstants.deleteNotification(id), {});
      
      if (response != null && response['success'] == true) {
        notifications.removeAt(index);
        _saveNotifications();
      }
    } catch (e) {
      // Fallback: Remove locally if API fails
      notifications.removeAt(index);
      _saveNotifications();
    }
  }

  /// 🧹 Clear All Notifications (Local)
  void clearNotifications() {
    notifications.clear();
    _saveNotifications();
  }

  void _handleMessage(RemoteMessage message) {
    if (message.notification != null) {
      fetchNotifications(); // Refresh list from server
    }
  }

  Future<void> _showLocalNotification(RemoteMessage message) async {
    if (message.notification == null) return;

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'roccoplay_channel', // Channel ID
      'RoccoPlay Notifications', // Channel Name
      channelDescription: 'Important notifications from RoccoPlay',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
      icon: '@mipmap/ic_launcher',
    );
    
    const NotificationDetails platformDetails =
        NotificationDetails(android: androidDetails);

    await _localNotificationsPlugin.show(
      message.hashCode,
      message.notification?.title,
      message.notification?.body,
      platformDetails,
      payload: message.data.toString(),
    );
  }

  void _loadNotifications() {
    try {
      var box = Hive.box('appBox');
      List? saved = box.get('notifications');
      if (saved != null) {
        // ✅ Robust conversion from Map<dynamic, dynamic> to Map<String, dynamic>
        final List<Map<String, dynamic>> convertedList = saved.map((item) {
          return Map<String, dynamic>.from(item as Map);
        }).toList();
        
        notifications.assignAll(convertedList);
      }
    } catch (e) {
      // Error handled silently
    }
  }

  void _saveNotifications() {
    try {
      var box = Hive.box('appBox');
      box.put('notifications', notifications.toList());
    } catch (e) {
      // Error handled silently
    }
  }
}
