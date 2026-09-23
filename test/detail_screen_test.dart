import 'package:bike_share/config.dart';
import 'package:bike_share/models/dock.dart';
import 'package:bike_share/models/hold_minutes.dart';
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

  Future<void> enterHold(WidgetTester tester, String text) =>
      tester.enterText(find.byKey(const Key('minutes-field')), text);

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

    await enterHold(tester, '15.0');
    await tapReserve(tester);

    expect(client.reserveCalls, 0);
  });

  testWidgets('sends a valid hold the rider typed', (tester) async {
    final client = await pumpDetail(tester);

    await enterHold(tester, '30');
    await tapReserve(tester);

    expect(client.requestedMinutes, [30]);
    expect(find.text(holdMinutesError), findsNothing);
  });

  for (final input in ['', '15.0', '${Config.holdMin - 1}', '${Config.holdMax + 1}', 'abc']) {
    testWidgets('refuses "$input" with a message and sends nothing', (tester) async {
      final client = await pumpDetail(tester);

      await enterHold(tester, input);
      await tapReserve(tester);

      expect(find.text(holdMinutesError), findsOneWidget);
      expect(client.reserveCalls, 0);
    });
  }

  testWidgets('clears the message once the rider edits the hold', (tester) async {
    await pumpDetail(tester);
    await enterHold(tester, 'abc');
    await tapReserve(tester);

    await enterHold(tester, '3');
    await tester.pump();

    expect(find.text(holdMinutesError), findsNothing);
  });
}
