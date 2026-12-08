import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/fcm_mesage_model.dart';

/// Top-level background message handler for FCM.
/// Must be outside any class and annotated with `@pragma('vm:entry-point')`.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Ensure Firebase is initialized before accessing services in background
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase.initializeApp in background failed or already initialized: $e');
  }
  debugPrint('Handling background message: ${message.messageId}');
}

class FcmService {
  static final FcmService _instance = FcmService._internal();
  factory FcmService() => _instance;
  FcmService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  final StreamController<FcmMessageModel> _messageStreamController =
  StreamController<FcmMessageModel>.broadcast();

  Stream<FcmMessageModel> get onMessageReceived => _messageStreamController.stream;

  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  NotificationSettings? _settings;
  NotificationSettings? get settings => _settings;

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  String? _initError;
  String? get initError => _initError;

  /// High importance notification channel for Android foreground notifications
  static const AndroidNotificationChannel _androidChannel = AndroidNotificationChannel(
    'high_importance_channel',
    'High Importance Notifications',
    description: 'This channel is used for important FCM push notifications.',
    importance: Importance.high,
  );

  /// Initialize Firebase Messaging & Local Notifications
  Future<bool> initialize() async {
    try {
      // Setup Local Notifications
      await _setupLocalNotification();

      // Set background handler
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      // Configure foreground presentation options for iOS/macOS
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // Request permission
      await requestPermission();

      // Get initial FCM Token
      await fetchToken();

      // Listen for Token Refresh
      _messaging.onTokenRefresh.listen((newToken) {
        _fcmToken = newToken;
        debugPrint('FCM Token Refreshed: $newToken');
      });

      // Handle Foreground Messages
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('Got a message whilst in the foreground!');
        _showForegroundNotification(message);

        final model = FcmMessageModel.fromRemoteMessage(
          message,
          MessageSource.foreground,
        );
        _messageStreamController.add(model);
      });

      // Handle Message Open when App in Background
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint('Notification clicked (App opened from background)!');
        final model = FcmMessageModel.fromRemoteMessage(
          message,
          MessageSource.openedApp,
        );
        _messageStreamController.add(model);
      });

      // Check if App was opened from Terminated state via Notification
      RemoteMessage? initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        debugPrint('App launched from terminated state via notification click!');
        final model = FcmMessageModel.fromRemoteMessage(
          initialMessage,
          MessageSource.initialMessage,
        );
        _messageStreamController.add(model);
      }

      _isInitialized = true;
      _initError = null;
      return true;
    } catch (e) {
      _initError = e.toString();
      _isInitialized = false;
      debugPrint('Error initializing FCM Service: $e');
      return false;
    }
  }

  /// Request Notification Permissions
  Future<NotificationSettings?> requestPermission() async {
    try {
      _settings = await _messaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );
      return _settings;
    } catch (e) {
      debugPrint('Error requesting notification permission: $e');
      return null;
    }
  }

  /// Fetch or refresh FCM Token
  Future<String?> fetchToken() async
  {
    try{
      if(kIsWeb)
      {
        _fcmToken = await _messaging.getToken();
      }
      else
      {
        _fcmToken = await _messaging.getToken();
      }
      debugPrint('FCM Token: $_fcmToken');
      return _fcmToken;
    }
    catch(e)
    {
      debugPrint('Error fetching FCM Token: $e');
      _initError = "Token Error: $e";
      return null;
    }
  }
  Future<void> _setupLocalNotification() async
  {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iOSInit = IOSInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false
    );
    const initSettings = InitializationSettings(
        android: androidInit,
        iOS: iOSInit);
    await _localNotifications.initialize(settings: initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response)
        {
          debugPrint("Local Notification Clicked : ${response.payload}");
        }
        );
    final androidImplementation = _localNotifications.
    resolvePlatformSpecificImplementation
    <AndroidFlutterLocalNotificationsPlugin>();

    if(androidImplementation != null){
     await androidImplementation.createNotificationChannel(_androidChannel);
    }
  }
  //Display a Head-up local Notification when FCM is received in the foreground
  void _showForegroundNotification ( RemoteMessage message)
  {
    RemoteNotification? notification = message.notification;
    AndroidNotification? android = message.notification?.android;

    if(notification != null)
    {
      _localNotifications.show(id: notification.hashCode,
      title: notification.title ?? "FCM Notification",
      body: notification.body ?? "",
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
            _androidChannel.id,
            _androidChannel.name,
        channelDescription: _androidChannel.description,
        icon: android?.smallIcon ?? '@mipmap/ic_launcher',
        importance: Importance.max,
        priority: Priority.high),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
        ),
        payload: message.data.isNotEmpty? message.data.toString() : null
      );
    }
  }
  void dispose()
  {
    _messageStreamController.close();
  }
}