import 'package:bike_share/config.dart';
import 'package:bike_share/models/dock.dart';
import 'package:bike_share/screens/detail_screen.dart';
import 'package:bike_share/state/dock_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  const dock = Dock(
    id: 'd1',
    stationRef: 'ST-01',
    bay: 1,
    status: DockStatus.free,
    capacity: 4,
    reservedCount: 0,
  );

  Future<FakeApiClient> pumpDetail(WidgetTester tester) async {
    final client = FakeApiClient(docks: [dock]);
    final controller = DockController(client: client, location: FakeLocationService());
    await controller.load();
    await tester.pumpWidget(
      MaterialApp(home: DockDetailScreen(controller: controller, dock: dock)),
    );
    return client;
  }

  Future<void> tapReserve(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('reserve-button')));
    await tester.pumpAndSettle();
  }

  testWidgets('reserves for the hold the form shows by default', (tester) async {
    final client = await pumpDetail(tester);
    final field = tester.widget<TextField>(find.byKey(const Key('minutes-field')));

    await tapReserve(tester);

    expect(field.controller!.text, '${Config.holdMinutes}');
    expect(client.requestedMinutes, [Config.holdMinutes]);
  });

  testWidgets('never sends a hold the rider did not enter', (tester) async {
    final client = await pumpDetail(tester);

    await tester.enterText(find.byKey(const Key('minutes-field')), '15.0');
    await tapReserve(tester);

    expect(client.reserveCalls, 0);
  });
}
