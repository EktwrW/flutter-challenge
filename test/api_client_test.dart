import 'dart:async';

import 'package:bike_share/api/client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  ApiClient silentApi() =>
      ApiClient(httpClient: MockClient((_) => Completer<http.Response>().future));

  testWidgets('fetching docks gives up on a silent network', (tester) async {
    Object? error;
    silentApi().fetchDocks().then((_) {}, onError: (Object e) {
      error = e;
    });

    await tester.pump(const Duration(minutes: 1));

    expect(error, isA<TimeoutException>());
  });

  testWidgets('a reservation gives up on a silent network', (tester) async {
    Object? error;
    silentApi().reserve('d1', 15).then((_) {}, onError: (Object e) {
      error = e;
    });

    await tester.pump(const Duration(minutes: 1));

    expect(error, isA<TimeoutException>());
  });
}
