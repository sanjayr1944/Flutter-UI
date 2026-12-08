# Flutter Firebase Cloud Messaging (FCM) & Local Notifications Guide

> **Created By:** Sanjay R - Flutter Developer  
> **Purpose:** Reference guide for interns to set up, configure, and test Push Notifications (Foreground, Background, and Terminated states) in Flutter Android apps.

---

## 1. Tested Package & Tooling Versions

Use these exact compatible versions in your project:

| Component | Version |
| :--- | :--- |
| Dart SDK | `^3.13.4` |
| `firebase_core` | `^5.2.0` |
| `firebase_messaging` | `^17.1.0` |
| `flutter_local_notifications` | `^23.0.4` |
| Android Gradle Plugin (`com.android.application`) | `9.1.1` |
| Google Services Plugin (`com.google.gms.google-services`) | `4.3.15` |
| Kotlin Android Plugin (`org.jetbrains.kotlin.android`) | `2.4.0` |
| `compileSdk` | `37` |
| `desugar_jdk_libs` | `2.1.4` |

> **Important:** `flutter_local_notifications: ^23.0.4` (and `androidx.core:1.19.0`) requires `compileSdk = 37`, which in turn requires Android Gradle Plugin `9.1.1` or higher (AGP `9.1.0` only supports up to SDK 36).

---

## 2. `pubspec.yaml`

Add the required dependencies:

```yaml
dependencies:
  flutter:
    sdk: flutter
  firebase_core: ^5.2.0
  firebase_messaging: ^17.1.0
  flutter_local_notifications: ^23.0.4
```

Run:
```bash
flutter pub get
```

---

## 3. Android Configuration

### 3.1 `android/settings.gradle.kts`

Ensure the Android Gradle Plugin is `9.1.1` (so `compileSdk = 37` is supported) and Google Services plugin is configured:

```kotlin
plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "9.1.1" apply false
    // START: FlutterFire Configuration
    id("com.google.gms.google-services") version("4.3.15") apply false
    // END: FlutterFire Configuration
    id("org.jetbrains.kotlin.android") version "2.4.0" apply false
}
```

### 3.2 `android/app/build.gradle.kts`

Enable **core library desugaring** (required by `flutter_local_notifications`) and set `compileSdk = 37`:

```kotlin
plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.fcm_test"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.example.fcm_test"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
```

### 3.3 `android/app/src/main/AndroidManifest.xml`

Add the required permissions (`POST_NOTIFICATIONS` is mandatory for Android 13+) and the default FCM notification channel/icon `<meta-data>` inside `<application>`:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.VIBRATE"/>

    <application
        android:label="fcm_test"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher">
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTop"
            android:taskAffinity=""
            android:theme="@style/LaunchTheme"
            android:configChanges="orientation|keyboardHidden|keyboard|screenSize|smallestScreenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode"
            android:hardwareAccelerated="true"
            android:windowSoftInputMode="adjustResize">
            <meta-data
                android:name="io.flutter.embedding.android.NormalTheme"
                android:resource="@style/NormalTheme" />
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
        </activity>

        <meta-data
            android:name="flutterEmbedding"
            android:value="2" />

        <!-- Default channel & icon for FCM when app is in background or terminated -->
        <meta-data
            android:name="com.google.firebase.messaging.default_notification_channel_id"
            android:value="high_importance_channel" />
        <meta-data
            android:name="com.google.firebase.messaging.default_notification_icon"
            android:resource="@mipmap/ic_launcher" />
    </application>
</manifest>
```

---

## 4. Dart Implementation (`lib/main.dart`)

> **API Note (`flutter_local_notifications` v23+):** Both `initialize(...)` and `show(...)` use **named parameters** (`settings:`, `id:`, `title:`, `body:`, `notificationDetails:`).

```dart
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'firebase_options.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

const AndroidNotificationChannel channel = AndroidNotificationChannel(
  'high_importance_channel',
  'High Importance Notifications',
  description: 'This channel is used for important notifications.',
  importance: Importance.high,
);

/// Top-level background/terminated message handler.
/// Must be annotated with @pragma('vm:entry-point').
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('Handling a background message: ${message.messageId}');

  // Data-only messages do not trigger a system tray notification automatically.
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
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  await flutterLocalNotificationsPlugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
  );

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

  Future<void> _initFcm() async {
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission();
      final token = await messaging.getToken();
      debugPrint('FCM Token: $token');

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
            Text(_status, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            const Text(
              'FCM Token:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SelectableText(_token ?? 'Fetching token...'),
            const SizedBox(height: 16),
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
```

---

## 5. Why Notifications May Fail in the Terminated State (Checklist)

1. **Force Stop vs. Swipe from Recents:**
   - Never use **Force Stop** in Android Settings when testing FCM—Android blocks all background broadcasts and FCM wakeups for force-stopped apps until the user manually reopens the app.
2. **OEM Battery & Autostart Restrictions (Xiaomi / MIUI / HyperOS, Oppo, Vivo, Realme):**
   - On Xiaomi/Redmi devices, swiping the app from Recents can kill the background process and block FCM wakeups unless you enable:
     - **Settings -> Apps -> Manage apps -> `fcm_test` -> Autostart -> ON**
     - **Settings -> Apps -> Manage apps -> `fcm_test` -> Battery saver -> No restrictions**
3. **Notification Payload vs. Data-Only Payload:**
   - **Notification payload** (`notification: { title, body }`) is displayed automatically by the Android system tray in background/terminated states using `default_notification_channel_id` from `AndroidManifest.xml`.
   - **Data-only payload** (`data: { title, body }`) wakes `_firebaseMessagingBackgroundHandler` and must explicitly call `flutterLocalNotificationsPlugin.show(...)`.
4. **High Priority Delivery:**
   - When sending via the FCM HTTP v1 API, set `"android": { "priority": "HIGH" }` so Doze mode does not delay delivery.

---

*Created By Sanjay R - Flutter Developer*
