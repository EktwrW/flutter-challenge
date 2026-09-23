import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/dock.dart';

class ApiException implements Exception {
  ApiException(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'ApiException($statusCode)';
}

/// Talks to the bike-share API. Injectable so tests can supply a fake.
class ApiClient {
  ApiClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  final http.Client _http;

  /// Every dock at the stations this rider can see.
  Future<List<Dock>> fetchDocks() async {
    final response = await _http.get(Uri.parse('${Config.apiBaseUrl}/docks'));
    if (response.statusCode != 200) {
      throw ApiException(response.statusCode);
    }
    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded
        .map((entry) => Dock.fromJson(entry as Map<String, dynamic>))
        .toList(growable: false);
  }

  /// Reserve a dock. Note the awaited round trip: the caller reads the dock's reserved count,
  /// calls this, then writes the new count back.
  Future<ReservationResult> reserve(String dockId, int minutes) async {
    final response = await _http.post(
      Uri.parse('${Config.apiBaseUrl}/reservations'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({'dock_id': dockId, 'minutes': minutes}),
    );
    if (response.statusCode != 201) {
      throw ApiException(response.statusCode);
    }
    return ReservationResult.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  /// Pushed by the station controller when a dock's state changes.
  Stream<Dock> dockUpdates() {
    return _updates.stream;
  }

  final StreamController<Dock> _updates = StreamController<Dock>.broadcast();

  /// Test seam: lets a fake push an update through the same path the real socket uses.
  void emitUpdate(Dock dock) => _updates.add(dock);

  /// Whether anything is currently subscribed. Used by tests to check a screen let go of the
  /// stream when it went away.
  bool get hasUpdateListeners => _updates.hasListener;

  void dispose() {
    _updates.close();
    _http.close();
  }
}
