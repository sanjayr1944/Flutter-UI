import 'dart:async';

import 'package:geolocator/geolocator.dart';

class LocationException implements Exception
{
  final String message;
  final bool isPermanentlyDenied;
  final bool isServiceDisabled;


  LocationException(
      this.message,{
        this.isPermanentlyDenied = false,
        this.isServiceDisabled = false,
  }
      );
  @override
   String toString() => message;
}



class MapServices
{
  //Ensure location service are enabled and return true if enabled
  //then return the users exact current [position]
  static Future<Position> getExactCurrentLocation() async
  {
    //1 - Check if location services are enabled , GPS service enabled
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if(!serviceEnabled)
    {
      throw LocationException("Location service are disabled. Please enable GPS!",
      isServiceDisabled: true);
    }
    //2 - Check if location permissions are granted

    LocationPermission permission = await Geolocator.checkPermission();

    if(permission == LocationPermission.denied)
    {
      permission = await Geolocator.requestPermission();
      if(permission == LocationPermission.denied)
      {
        throw LocationException("Location Permissions are denied");
      }
    }
    if( permission == LocationPermission.deniedForever)
    {
      throw LocationException("Location Permissions are denied forever",
      isPermanentlyDenied: true);
    }
    //3 - Get the current location, falling back to last known position on timeout
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } on TimeoutException {
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) {
        return lastKnown;
      }
      throw LocationException(
        "Timed out getting current location. Ensure GPS has a signal and try again.",
      );
    }
  }
  //Stream Live Exact Location updates when the user moves
  static Stream<Position> matchExactLocation({int distanceFilterMeters = 5})
  {
    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: distanceFilterMeters,
      )
    );
  }
}