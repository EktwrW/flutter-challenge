import 'dart:async';

import 'package:bike_share/api/client.dart';
import 'package:bike_share/models/dock.dart';
import 'package:bike_share/services/location_service.dart';
import 'package:flutter/services.dart';

/// Stands in for the real client. Extends it so the pushed-update stream and its `emitUpdate`
/// seam behave exactly as in production; only the two network calls are replaced.
class FakeApiClient extends ApiClient {
  FakeApiClient({
    this.docks = const [],
    this.acceptReservations = true,
    this.failFetch = false,
    this.failReserve = false,
    this.failReserveStatus = 500,
    this.reserveTimesOut = false,
    this.reserveDelay = const Duration(milliseconds: 2),
  });

  List<Dock> docks;
  bool acceptReservations;
  bool failFetch;
  bool failReserve;
  int failReserveStatus;
  bool reserveTimesOut;

  /// Models the round trip. This is the window the reserve flow has to be safe across.
  Duration reserveDelay;

  int fetchCalls = 0;
  int reserveCalls = 0;
  final requestedMinutes = <int>[];

  @override
  Future<List<Dock>> fetchDocks() async {
    fetchCalls += 1;
    if (failFetch) {
      throw ApiException(503);
    }
    return docks;
  }

  @override
  Future<ReservationResult> reserve(String dockId, int minutes) async {
    reserveCalls += 1;
    requestedMinutes.add(minutes);
    await Future<void>.delayed(reserveDelay);
    if (reserveTimesOut) {
      throw TimeoutException('no answer');
    }
    if (failReserve) {
      throw ApiException(failReserveStatus);
    }
    return ReservationResult(id: 'res_$reserveCalls', accepted: acceptReservations);
  }
}

/// Stands in for the platform channel so no test needs a device. `failWith` models the platform
/// refusing — a rider who has not granted location is the common case.
class FakeLocationService extends LocationService {
  FakeLocationService({
    this.fix = const DeviceLocation(latitude: 51.5007, longitude: -0.1246),
    this.failWith,
    this.neverAnswers = false,
  });

  final DeviceLocation? fix;
  final PlatformException? failWith;

  /// Models a platform call that is never replied to.
  final bool neverAnswers;

  int requestCalls = 0;

  @override
  Future<DeviceLocation?> requestLocation() async {
    requestCalls += 1;
    if (neverAnswers) return Completer<DeviceLocation?>().future;
    final failure = failWith;
    if (failure != null) {
      throw failure;
    }
    return fix;
  }
}
