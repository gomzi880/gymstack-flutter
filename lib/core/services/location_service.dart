import 'dart:async';
import 'package:geolocator/geolocator.dart';

class GeoPoint {
  final double latitude;
  final double longitude;

  const GeoPoint({
    required this.latitude,
    required this.longitude,
  });
}

class LocationServiceException implements Exception {
  final String message;
  final bool permanentlyDenied;

  const LocationServiceException(this.message, {this.permanentlyDenied = false});

  @override
  String toString() => message;
}

/// Cross-platform GPS helper for Android and iOS using `geolocator`.
class LocationService {
  LocationService._();
  static final LocationService instance = LocationService._();

  /// Optional test hook so widget/unit tests can simulate GPS without platform channels.
  Future<GeoPoint> Function()? debugLocationOverride;

  Future<GeoPoint> getCurrentLocation() async {
    final override = debugLocationOverride;
    if (override != null) {
      return override();
    }

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationServiceException(
        'GPS location services are disabled. Please turn on Location in device settings.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw const LocationServiceException(
          'Location permission is required. Please grant location access and try again.',
        );
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw const LocationServiceException(
        'Location permission is permanently denied. Please enable Location access for GymStack in App Settings.',
        permanentlyDenied: true,
      );
    }

    Position? position;
    try {
      position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 12),
      );
    } on TimeoutException {
      position = await Geolocator.getLastKnownPosition();
    } catch (_) {
      position = await Geolocator.getLastKnownPosition();
    }

    if (position == null) {
      throw const LocationServiceException(
        'Unable to acquire GPS fix. Please ensure GPS is active and try again.',
      );
    }

    return GeoPoint(
      latitude: position.latitude,
      longitude: position.longitude,
    );
  }

  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}
