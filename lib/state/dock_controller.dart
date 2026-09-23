import 'dart:async';

import 'package:flutter/foundation.dart';

import '../api/client.dart';
import '../models/dock.dart';
import '../models/hold_minutes.dart';
import '../services/location_service.dart';

/// What happened to a reservation, so the screen can tell the rider.
enum ReservationOutcome { reserved, unavailable, failed, unconfirmed, inFlight, invalidHold }

/// Holds the dock list for both screens.
class DockController extends ChangeNotifier {
  DockController({ApiClient? client, LocationService? location})
      : _client = client ?? ApiClient(),
        _ownsClient = client == null,
        _location = location ?? LocationService();

  final ApiClient _client;
  final bool _ownsClient;
  final LocationService _location;

  List<Dock> docks = const [];
  bool loading = false;
  bool loadFailed = false;
  final _inFlight = <String>{};

  bool get reserving => _inFlight.isNotEmpty;

  bool isReserving(String dockId) => _inFlight.contains(dockId);

  /// Where the rider is, used to put the docks nearest them first. Null until the platform answers.
  DeviceLocation? location;

  StreamSubscription<Dock>? _updates;
  var _screensListening = 0;
  var _disposed = false;

  /// Start listening for pushed dock changes so both screens stay current. Each screen balances
  /// its call with [stopListening]; the stream is released when the last one does.
  void listen() {
    _screensListening += 1;
    _updates ??= _client.dockUpdates().listen((dock) {
      docks = docks.map((row) => row.id == dock.id ? dock : row).toList();
      notifyListeners();
    });
  }

  void stopListening() {
    if (_screensListening == 0) return;
    _screensListening -= 1;
    if (_screensListening == 0) {
      _updates?.cancel();
      _updates = null;
    }
  }

  Dock? dockById(String dockId) => docks.where((dock) => dock.id == dockId).firstOrNull;

  @override
  void notifyListeners() {
    // Loads and reservations can finish after whoever owns us has disposed us.
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _updates?.cancel();
    if (_ownsClient) _client.dispose();
    super.dispose();
  }

  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      docks = await _client.fetchDocks();
      loadFailed = false;
    } on Exception {
      // Riders are often on patchy mobile data; a failed refresh keeps the previous list.
      loadFailed = true;
    } finally {
      loading = false;
      notifyListeners();
    }

    try {
      location = await _location.requestLocation().timeout(_locationTimeout);
      notifyListeners();
    } on Exception {
      // Denied, failed or never answered: the docks are already on screen.
    }
  }

  static const _locationTimeout = Duration(seconds: 10);

  List<Dock>? _sortedFrom;
  List<Dock> _sorted = const [];

  /// Docks a rider can reserve right now, with the busiest stations first so the map ordering
  /// matches what they see. Recomputed only when [docks] is replaced, not on every build.
  List<Dock> availableSortedByPressure() {
    if (!identical(_sortedFrom, docks)) {
      _sorted = _sortByPressure(docks);
      _sortedFrom = docks;
    }
    return _sorted;
  }

  static List<Dock> _sortByPressure(List<Dock> docks) {
    final stations = <String, ({int used, int total})>{};
    for (final dock in docks) {
      final (:used, :total) = stations[dock.stationRef] ?? (used: 0, total: 0);
      stations[dock.stationRef] = (used: used + dock.reservedCount, total: total + dock.capacity);
    }
    // Pressure = how full the dock's station is, in percent.
    int pressure(Dock dock) => switch (stations[dock.stationRef]!) {
          (used: _, total: 0) => 0,
          (:final used, :final total) => 100 * used ~/ total,
        };

    final free = docks.where((dock) => dock.isFree).toList()
      ..sort((a, b) {
        final byPressure = pressure(b).compareTo(pressure(a));
        if (byPressure != 0) return byPressure;
        final byStation = a.stationRef.compareTo(b.stationRef);
        return byStation != 0 ? byStation : a.bay.compareTo(b.bay);
      });
    return List.unmodifiable(free);
  }

  /// Reserve a dock and reflect it locally so the row updates without waiting for a refresh.
  Future<ReservationOutcome> reserve(String dockId, int minutes) async {
    if (!isAllowedHold(minutes)) return .invalidHold;
    if (isReserving(dockId)) return .inFlight;
    final before = dockById(dockId);
    if (before == null || !before.isFree) return .unavailable;

    _inFlight.add(dockId);
    notifyListeners();
    try {
      final result = await _client.reserve(dockId, minutes);
      if (!result.accepted) return .unavailable;
      _markReserved(before);
      return .reserved;
    } on TimeoutException {
      unawaited(load()); // It may have gone through: show the server's view.
      return .unconfirmed;
    } on Exception catch (error) {
      return switch (error) {
        ApiException(statusCode: 409) => .unavailable,
        _ => .failed,
      };
    } finally {
      _inFlight.remove(dockId);
      notifyListeners();
    }
  }

  /// A push or refresh that replaced the row mid-flight already counts this reservation.
  void _markReserved(Dock before) {
    docks = [
      for (final row in docks)
        identical(row, before)
            ? row.copyWith(status: .reserved, reservedCount: row.reservedCount + 1)
            : row,
    ];
  }
}
