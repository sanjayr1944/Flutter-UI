import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'firebase_options.dart';

/// Global plugin instance used to display local notifications on Android
/// (both in the foreground and for data-only background messages).
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

/// Android 8.0+ (API 26+) requires every notification to belong to a channel.
/// Using [Importance.high] enables heads-up (pop-up) notifications.
/// Note: The channel ID ('high_importance_channel') must match the value in
/// AndroidManifest.xml (`com.google.firebase.messaging.default_notification_channel_id`).
const AndroidNotificationChannel channel = AndroidNotificationChannel(
  'high_importance_channel',
  'High Importance Notifications',
  description: 'This channel is used for important notifications.',
  importance: Importance.high,
);

/// Top-level background/terminated message handler.
///
/// IMPORTANT FOR BEGINNERS:
/// 1. This MUST be a top-level function (outside any class).
/// 2. `@pragma('vm:entry-point')` prevents Dart's tree-shaker from removing it
///    in release builds, because Android invokes it in a separate background isolate.
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Initialize Firebase inside this background isolate before using any Firebase API.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('Handling a background message: ${message.messageId}');

  // If the FCM payload has a `notification` block, Android shows it automatically.
  // However, data-only messages (`message.notification == null`) do NOT show a
  // system tray notification automatically—we must display one manually here.
  if (message.notification == null && message.data.isNotEmpty) {
    await flutterLocalNotificationsPlugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    final title = message.data['title']?.toString() ?? 'New Notification';
    final body = message.data['body']?.toString() ?? message.data.toString();
    await _showNotification(
      id: message.hashCode,
      title: title,
      body: body,
    );
  }
}

/// Helper function to display a local notification using our high-importance channel.
/// Uses `flutter_local_notifications` v23+ named parameters (`id:`, `title:`, etc.).
Future<void> _showNotification({
  required int id,
  required String title,
  required String body,
}) async {
  await flutterLocalNotificationsPlugin.show(
    id: id,
    title: title,
    body: body,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        channel.id,
        channel.name,
        channelDescription: channel.description,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
    ),
  );
}

void main() async {
  // Required before calling any async platform channel code in main().
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase using the generated options for the current platform.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Register the handler that runs when a message arrives in background/terminated state.
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Initialize the local notifications plugin with the app launcher icon.
  await flutterLocalNotificationsPlugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
  );

  // Register our high-importance notification channel with Android.
  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: FcmHomePage(),
    );
  }
}

class FcmHomePage extends StatefulWidget {
  const FcmHomePage({super.key});

  @override
  State<FcmHomePage> createState() => _FcmHomePageState();
}

class _FcmHomePageState extends State<FcmHomePage> {
  String? _token;
  String _status = 'Initializing FCM...';

  @override
  void initState() {
    super.initState();
    _initFcm();
  }

  /// Requests notification permission, fetches the device's FCM token,
  /// and sets up listeners for foreground messages and token refreshes.
  Future<void> _initFcm() async {
    try {
      final messaging = FirebaseMessaging.instance;

      // On Android 13+ (API 33+) and iOS, the user must grant notification permission.
      final settings = await messaging.requestPermission();

      // Retrieve the unique FCM registration token for this device/app install.
      // Send test notifications to this token from Firebase Console or your backend.
      final token = await messaging.getToken();
      debugPrint('FCM Token: $token');

      // Foreground listener: Android does NOT auto-show FCM notifications while
      // the app is open on screen, so we display them via flutter_local_notifications.
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final notification = message.notification;
        if (notification != null) {
          _showNotification(
            id: notification.hashCode,
            title: notification.title ?? 'FCM Notification',
            body: notification.body ?? '',
          );
        }
      });

      // Listen for token rotation (e.g., app reinstall, data clear, or periodic refresh).
      messaging.onTokenRefresh.listen((newToken) {
        debugPrint('FCM Token Refreshed: $newToken');
        if (mounted) {
          setState(() => _token = newToken);
        }
      });

      if (mounted) {
        setState(() {
          _token = token;
          _status = 'Permission: ${settings.authorizationStatus.name}';
        });
      }
    } catch (e) {
      debugPrint('FCM init error: $e');
      if (mounted) {
        setState(() => _status = 'Error: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('FCM Test')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Shows whether notification permission was granted or denied.
            Text(_status, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            const Text(
              'FCM Token:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            // SelectableText allows selecting/copying the token directly from the screen.
            SelectableText(_token ?? 'Fetching token...'),
            const SizedBox(height: 16),
            // Copies the FCM token to the device clipboard for easy testing.
            ElevatedButton(
              onPressed: _token == null
                  ? null
                  : () async {
                      await Clipboard.setData(ClipboardData(text: _token!));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('FCM token copied')),
                        );
                      }
                    },
              child: const Text('Copy Token'),
            ),
            const SizedBox(height: 8),
            // Triggers a local notification to verify channel & permissions work offline.
            OutlinedButton(
              onPressed: () => _showNotification(
                id: 0,
                title: 'Test Notification',
                body: 'Local notification is working!',
              ),
              child: const Text('Send Test Local Notification'),
            ),
          ],
        ),
      ),
    );
  }
}
