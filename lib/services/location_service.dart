import 'package:flutter/services.dart';

/// Where the rider is, as reported by the platform.
class DeviceLocation {
  const DeviceLocation({required this.latitude, required this.longitude});

  factory DeviceLocation.fromMap(Map<String, Object?> raw) {
    return DeviceLocation(
      latitude: (raw['latitude'] as num).toDouble(),
      longitude: (raw['longitude'] as num).toDouble(),
    );
  }

  final double latitude;
  final double longitude;
}

/// Reads the device location over a method channel. The iOS and Android implementations live in
/// `native/` — see `native/README.md`.
///
/// Injectable so tests can supply a fake, the same way `ApiClient` is.
class LocationService {
  static const MethodChannel _channel = MethodChannel('city.bikeshare/location');

  /// The rider's current position, or null if the platform has no fix to give.
  ///
  /// Throws [PlatformException] when the platform refuses — a denied permission is the common case.
  Future<DeviceLocation?> requestLocation() async {
    try {
      final raw = await _channel.invokeMapMethod<String, Object?>('getLocation');
      return raw == null ? null : DeviceLocation.fromMap(raw);
    } on MissingPluginException {
      // No platform implementation registered. That is desktop and the test harness, not a rider
      // whose permission was refused, so it is not something the UI should report.
      return null;
    }
  }
}
