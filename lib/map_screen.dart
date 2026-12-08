import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_map/services/map_services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final Completer<GoogleMapController> _mapController = Completer();

  Position? _currentPosition;
  String? _errorMessage;
  bool _isLoading = true;
  bool _isPermanentlyDenied = false;
  bool _isServiceDisabled = false;

  //FallBack camera position before exact location is available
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
      _isPermanentlyDenied = false;
      _isServiceDisabled = false;
    });

    try {
      final position = await MapServices.getExactCurrentLocation();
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
        _errorMessage = "Failed to get Location: $e";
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

  Set<Marker> _buildMarker() {
    if (_currentPosition == null) return {};

    final pos = _currentPosition!;
    return {
      Marker(
        markerId: MarkerId("user_exact_location"),
        position: LatLng(pos.latitude, pos.longitude),
        infoWindow: InfoWindow(
          title: "Your Location",
          snippet:
              'Lat: ${pos.latitude.toStringAsFixed(6)}, '
              'Lng: ${pos.longitude.toStringAsFixed(6)}(${pos.accuracy.toStringAsFixed(1)})',
        ),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Google Map - Exact Location")),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: _defaultCamera,
            myLocationEnabled: _currentPosition != null,
            myLocationButtonEnabled: true,
            markers: _buildMarker(),
            onMapCreated: (controller) {
              if (!_mapController.isCompleted) {
                _mapController.complete(controller);
              }
              if (_currentPosition != null) {
                _moveCameraToPosition(_currentPosition!);
              }
            },
          ),
          if (_isLoading) Center(child: CircularProgressIndicator()),
          if (_errorMessage != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 24,
              child: Card(
                color: Colors.red.shade50,
                child: Padding(
                  padding: EdgeInsets.all(11),
                  child: Column(
                    mainAxisSize: .min,
                    children: [
                      Text(
                        _errorMessage!,
                        style: TextStyle(color: Colors.red.shade900),
                      ),
                      SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: .end,
                        children: [
                          if (_isPermanentlyDenied)
                            TextButton(
                              onPressed: Geolocator.openAppSettings,
                              child: Text("Open App Settings"),
                            ),
                          if (_isServiceDisabled)
                            TextButton(
                              onPressed: Geolocator.openLocationSettings,
                              child: Text("Enable GPS"),
                            ),
                          ElevatedButton(
                            onPressed: _loadExactLocation,
                            child: Text("Retry"),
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
        tooltip: "Get Exact Location",
        child: Icon(Icons.my_location),
      ),
    );
  }
}
