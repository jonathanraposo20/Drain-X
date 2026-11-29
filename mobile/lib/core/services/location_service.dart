import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../../l10n/app_localizations.dart';

enum LocationErrorCode {
  gpsDisabled,
  permissionDenied,
  permissionDeniedForever,
  timeout,
  unknown,
}

class LocationResult {
  final double? latitude;
  final double? longitude;
  final double? accuracyMeters;
  final String? errorMessage;
  final LocationErrorCode? errorCode;
  final String? errorDetails;
  final bool isPermissionDenied;
  final bool isPermissionPermanentlyDenied;
  final bool isServiceDisabled;
  final bool isTimeout;

  const LocationResult.success({
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
  })  : errorMessage = null,
        errorCode = null,
        errorDetails = null,
        isPermissionDenied = false,
        isPermissionPermanentlyDenied = false,
        isServiceDisabled = false,
        isTimeout = false;

  const LocationResult.failure({
    required this.errorMessage,
    this.errorCode,
    this.errorDetails,
    this.isPermissionDenied = false,
    this.isPermissionPermanentlyDenied = false,
    this.isServiceDisabled = false,
    this.isTimeout = false,
  })  : latitude = null,
        longitude = null,
        accuracyMeters = null;

  bool get isSuccess => latitude != null && longitude != null;

  String localizedErrorMessage(AppLocalizations l10n) {
    switch (errorCode) {
      case LocationErrorCode.gpsDisabled:
        return l10n.locationGpsDisabled;
      case LocationErrorCode.permissionDenied:
        return l10n.locationPermissionDenied;
      case LocationErrorCode.permissionDeniedForever:
        return l10n.locationPermissionDeniedForever;
      case LocationErrorCode.timeout:
        return l10n.locationTimeout;
      case LocationErrorCode.unknown:
        return l10n.locationFailed(errorDetails ?? '');
      case null:
        return errorMessage ?? '';
    }
  }
}

abstract class LocationService {
  Future<LocationResult> getCurrentLocation({
    Duration timeout = const Duration(seconds: 12),
  });
  Future<bool> openAppSettings();
  Future<bool> openLocationSettings();
}

class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<LocationResult> getCurrentLocation({
    Duration timeout = const Duration(seconds: 12),
  }) async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationResult.failure(
          errorCode: LocationErrorCode.gpsDisabled,
          errorMessage: 'Device location services (GPS) are currently disabled. Please enable location services in device settings.',
          isServiceDisabled: true,
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return const LocationResult.failure(
            errorCode: LocationErrorCode.permissionDenied,
            errorMessage: 'Location permission was denied. You may enter coordinates manually or retry.',
            isPermissionDenied: true,
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationResult.failure(
          errorCode: LocationErrorCode.permissionDeniedForever,
          errorMessage: 'Location permission is permanently denied in system settings. Please enable permission in App Settings or enter coordinates manually.',
          isPermissionPermanentlyDenied: true,
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: timeout,
        ),
      );

      return LocationResult.success(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: position.accuracy > 0 ? position.accuracy : null,
      );
    } on TimeoutException {
      return const LocationResult.failure(
        errorCode: LocationErrorCode.timeout,
        errorMessage: 'GPS acquisition timed out waiting for satellite fix. Please retry or enter coordinates manually.',
        isTimeout: true,
      );
    } catch (e) {
      return LocationResult.failure(
        errorCode: LocationErrorCode.unknown,
        errorDetails: e.toString(),
        errorMessage: 'Location acquisition failed: ${e.toString()}',
      );
    }
  }

  @override
  Future<bool> openAppSettings() async {
    if (kIsWeb) return false;
    return Geolocator.openAppSettings();
  }

  @override
  Future<bool> openLocationSettings() async {
    if (kIsWeb) return false;
    return Geolocator.openLocationSettings();
  }
}
