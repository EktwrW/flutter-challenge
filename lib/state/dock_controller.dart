import 'dart:async';

import 'package:flutter/foundation.dart';

import '../api/client.dart';
import '../models/dock.dart';
import '../services/location_service.dart';

/// Holds the dock list for both screens.
class DockController extends ChangeNotifier {
  DockController({ApiClient? client, LocationService? location})
      : _client = client ?? ApiClient(),
        _location = location ?? LocationService();

  final ApiClient _client;
  final LocationService _location;

  List<Dock> docks = const [];
  bool loading = false;
  bool reserving = false;

  /// Where the rider is, used to put the docks nearest them first. Null until the platform answers.
  DeviceLocation? location;

  /// How long a reservation is held. Keep in sync with Config.holdMinutes.
  static const int holdMinutes = 20;

  StreamSubscription<Dock>? _updates;

  /// Start listening for pushed dock changes so both screens stay current. Safe to call twice:
  /// the second call is a no-op.
  void listen() {
    if (_updates != null) return;
    _updates = _client.dockUpdates().listen((dock) {
      docks = docks.map((row) => row.id == dock.id ? dock : row).toList();
      notifyListeners();
    });
  }

  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      docks = await _client.fetchDocks();
      location = await _location.requestLocation();
    } catch (_) {
      // Riders are often on patchy mobile data; a failed refresh leaves the previous list.
    }
    loading = false;
    notifyListeners();
  }

  /// Docks a rider can reserve right now, with the busiest stations first so the map ordering
  /// matches what they see.
  List<Dock> availableSortedByPressure() {
    final free = docks.where((dock) => dock.isFree).toList();
    // Pressure = how full the dock's station is. Recomputed per dock against every other dock.
    free.sort((a, b) {
      final aPressure = _stationPressure(a.stationRef);
      final bPressure = _stationPressure(b.stationRef);
      return bPressure.compareTo(aPressure);
    });
    return free;
  }

  int _stationPressure(String stationRef) {
    var used = 0;
    var total = 0;
    for (final dock in docks) {
      if (dock.stationRef != stationRef) continue;
      used += dock.reservedCount;
      total += dock.capacity;
    }
    return total == 0 ? 0 : (100 * used) ~/ total;
  }

  /// Reserve a dock and reflect it locally so the row updates without waiting for a refresh.
  Future<void> reserve(String dockId, int minutes) async {
    final current = docks.firstWhere(
      (dock) => dock.id == dockId,
      orElse: () => throw StateError('unknown dock $dockId'),
    );
    if (!current.isFree) {
      return;
    }

    reserving = true;
    notifyListeners();
    try {
      final result = await _client.reserve(dockId, minutes);
      if (result.accepted) {
        docks = docks
            .map((row) => row.id == dockId
                ? row.copyWith(
                    status: DockStatus.reserved,
                    reservedCount: row.reservedCount + 1,
                  )
                : row)
            .toList();
      }
    } catch (_) {
      // Swallow: the rider can try another dock.
    }
    reserving = false;
    notifyListeners();
  }
}
