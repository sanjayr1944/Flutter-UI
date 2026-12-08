# Flutter Google Maps & Exact User Location Guide

> **Project:** `fcm_test` (`com.example.fcm_test`)  
> **Purpose:** Step-by-step guide to integrate Google Maps in Flutter and retrieve the user's exact GPS location on Android and iOS.

---

## 1. Dependencies (`pubspec.yaml`)

Add `google_maps_flutter` for rendering the map and `geolocator` for fetching the user's exact GPS coordinates and handling location permissions:

```yaml
dependencies:
  flutter:
    sdk: flutter
  google_maps_flutter: ^2.10.0
  geolocator: ^13.0.2
  # Optional: convert latitude/longitude into a street address
  # geocoding: ^3.0.0
```

Install the packages:

```bash
flutter pub get
```

---

## 2. Google Cloud Console Setup

Before running the app, ensure the following are enabled in your Google Cloud project for API key `AIzaSyBPiQCqjWxEg3BgmbgYShZbLeMlJw-0Xv0`:

1. Enable **Maps SDK for Android** and **Maps SDK for iOS** in **APIs & Services → Library**.
2. Ensure **Billing** is linked to the Google Cloud project (Google Maps Platform requires an active billing account even for free-tier usage).
3. **(Recommended for Production)** Restrict the API key in **APIs & Services → Credentials**:
   - **Android apps:** Restrict to package name `com.example.fcm_test` and your debug/release SHA-1 fingerprint.
   - **iOS apps:** Restrict to your iOS Bundle Identifier.
   - **API restrictions:** Restrict the key to **Maps SDK for Android** and **Maps SDK for iOS** only.

---

## 3. Android Configuration

### 3.1 `android/app/build.gradle.kts`

`google_maps_flutter` requires `minSdk` of at least **21**. Keep your existing `compileSdk = 37` and verify `minSdk`:

```kotlin
defaultConfig {
    applicationId = "com.example.fcm_test"
    minSdk = maxOf(flutter.minSdkVersion, 21)
    targetSdk = flutter.targetSdkVersion
    versionCode = flutter.versionCode
    versionName = flutter.versionName
}
```

### 3.2 `android/app/src/main/AndroidManifest.xml`

1. Add location permissions (`ACCESS_FINE_LOCATION` is required for **exact** GPS location).
2. Add the Google Maps API key `<meta-data>` inside `<application>`:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.VIBRATE"/>

    <!-- Location permissions for exact GPS location -->
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>

    <application
        android:label="fcm_test"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher">

        <!-- Google Maps API Key -->
        <meta-data
            android:name="com.google.android.geo.API_KEY"
            android:value="AIzaSyBPiQCqjWxEg3BgmbgYShZbLeMlJw-0Xv0"/>

        <activity
            android:name=".MainActivity"
            ... >
            ...
        </activity>
        ...
    </application>
</manifest>
```

---

## 4. iOS Configuration

### 4.1 `ios/Podfile`

Ensure the iOS deployment target is at least `14.0`:

```ruby
platform :ios, '14.0'
```

### 4.2 `ios/Runner/Info.plist`

Add the location usage description inside the root `<dict>` so iOS prompts the user for permission:

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>This app needs access to your location to show your exact position on the map.</string>
```

### 4.3 `ios/Runner/AppDelegate.swift`

Import `GoogleMaps` and provide the API key inside `application(_:didFinishLaunchingWithOptions:)`:

```swift
import Flutter
import UIKit
import GoogleMaps

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GMSServices.provideAPIKey("AIzaSyBPiQCqjWxEg3BgmbgYShZbLeMlJw-0Xv0")
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
```

---

## 5. Exact Location Service (`lib/services/location_service.dart`)

Create `lib/services/location_service.dart` to check GPS availability, request runtime permissions, and retrieve the user's exact coordinates (`LocationAccuracy.best` / `LocationAccuracy.high`):

```dart
import 'package:geolocator/geolocator.dart';

class LocationException implements Exception {
  final String message;
  final bool isPermanentlyDenied;
  final bool isServiceDisabled;

  LocationException(
    this.message, {
    this.isPermanentlyDenied = false,
    this.isServiceDisabled = false,
  });

  @override
  String toString() => message;
}

class LocationService {
  /// Ensures location services are enabled and permissions are granted,
  /// then returns the user's exact current [Position].
  static Future<Position> getExactCurrentLocation() async {
    // 1. Check if device GPS / location service is enabled
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw LocationException(
        'Location services are disabled. Please enable GPS.',
        isServiceDisabled: true,
      );
    }

    // 2. Check & request location permission
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw LocationException('Location permission was denied.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw LocationException(
        'Location permissions are permanently denied. Please enable them in App Settings.',
        isPermanentlyDenied: true,
      );
    }

    // 3. Fetch exact GPS position (best accuracy)
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.best,
        timeLimit: Duration(seconds: 15),
      ),
    );
  }

  /// Optional: Stream live exact location updates as the user moves.
  static Stream<Position> watchExactLocation({int distanceFilterMeters = 5}) {
    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: distanceFilterMeters,
      ),
    );
  }
}
```

---

## 6. Google Map Screen (`lib/map_screen.dart`)

Create a screen that fetches the user's exact location, centers the map camera on their coordinates, enables the blue "my location" dot, and places a marker at their exact position:

```dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'services/location_service.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final Completer<GoogleMapController> _mapController = Completer();

  Position? _currentPosition;
  String? _errorMessage;
  bool _isPermanentlyDenied = false;
  bool _isServiceDisabled = false;
  bool _isLoading = true;

  // Fallback camera position before exact location resolves
  static const CameraPosition _defaultCamera = CameraPosition(
    target: LatLng(0, 0),
    zoom: 2,
  );

  @override
  void initState() {
    super.initState();
    _loadExactLocation();
  }

  Future<void> _loadExactLocation() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final position = await LocationService.getExactCurrentLocation();
      if (!mounted) return;

      setState(() {
        _currentPosition = position;
        _isLoading = false;
      });

      await _moveCameraToPosition(position);
    } on LocationException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isPermanentlyDenied = e.isPermanentlyDenied;
        _isServiceDisabled = e.isServiceDisabled;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Failed to get location: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _moveCameraToPosition(Position position) async {
    if (!_mapController.isCompleted) return;
    final controller = await _mapController.future;
    await controller.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: LatLng(position.latitude, position.longitude),
          zoom: 17.0,
        ),
      ),
    );
  }

  Set<Marker> _buildMarkers() {
    if (_currentPosition == null) return {};
    final pos = _currentPosition!;
    return {
      Marker(
        markerId: const MarkerId('user_exact_location'),
        position: LatLng(pos.latitude, pos.longitude),
        infoWindow: InfoWindow(
          title: 'Your Exact Location',
          snippet:
              'Lat: ${pos.latitude.toStringAsFixed(6)}, Lng: ${pos.longitude.toStringAsFixed(6)} (±${pos.accuracy.toStringAsFixed(1)}m)',
        ),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Google Map - Exact Location')),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: _defaultCamera,
            myLocationEnabled: _currentPosition != null,
            myLocationButtonEnabled: true,
            compassEnabled: true,
            markers: _buildMarkers(),
            onMapCreated: (controller) {
              if (!_mapController.isCompleted) {
                _mapController.complete(controller);
              }
              if (_currentPosition != null) {
                _moveCameraToPosition(_currentPosition!);
              }
            },
          ),
          if (_isLoading)
            const Center(child: CircularProgressIndicator()),
          if (_errorMessage != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 24,
              child: Card(
                color: Colors.red.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _errorMessage!,
                        style: TextStyle(color: Colors.red.shade900),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (_isPermanentlyDenied)
                            TextButton(
                              onPressed: Geolocator.openAppSettings,
                              child: const Text('Open App Settings'),
                            ),
                          if (_isServiceDisabled)
                            TextButton(
                              onPressed: Geolocator.openLocationSettings,
                              child: const Text('Enable GPS'),
                            ),
                          ElevatedButton(
                            onPressed: _loadExactLocation,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _loadExactLocation,
        tooltip: 'Find My Exact Location',
        child: const Icon(Icons.my_location),
      ),
    );
  }
}
```

---

## 7. Quick Verification & Troubleshooting

| Issue | Fix |
| :--- | :--- |
| **Blank/grey map grid on Android** | Verify `Maps SDK for Android` is enabled in Google Cloud Console, billing is active, and `com.google.android.geo.API_KEY` is inside `<application>` in `AndroidManifest.xml`. |
| **Crash on iOS launch** | Verify `GMSServices.provideAPIKey(...)` is called in `AppDelegate.swift` and `platform :ios, '14.0'` is set in `ios/Podfile` (then run `cd ios && pod install`). |
| **Location is inaccurate or slow** | Ensure `ACCESS_FINE_LOCATION` is declared (not just `ACCESS_COARSE_LOCATION`). On Android Emulator, set a mock location in **Extended Controls (`...`) → Location**. |
| **`PlatformException` or timeout** | Increase `timeLimit` in `LocationSettings` or test outdoors / on a physical device where GPS satellites are reachable. |
