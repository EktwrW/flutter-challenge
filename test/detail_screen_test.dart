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

  Future<FakeApiClient> pumpDetail(WidgetTester tester, {FakeApiClient? client}) async {
    client ??= FakeApiClient(docks: [dock]);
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

  testWidgets('disables Reserve while the reservation is in flight', (tester) async {
    final client = await pumpDetail(
      tester,
      client: FakeApiClient(docks: [dock], reserveDelay: const Duration(seconds: 2)),
    );

    await tester.tap(find.byKey(const Key('reserve-button')));
    await tester.pump();
    final button = tester.widget<FilledButton>(find.byKey(const Key('reserve-button')));
    await tester.tap(find.byKey(const Key('reserve-button')));
    await tester.pumpAndSettle(const Duration(seconds: 3));

    expect(button.onPressed, isNull);
    expect(client.reserveCalls, 1);
  });

  testWidgets('confirms the hold once the dock is reserved', (tester) async {
    await pumpDetail(tester);

    await tapReserve(tester);

    expect(find.text('Dock held for ${Config.holdMinutes} minutes.'), findsOneWidget);
  });

  testWidgets('tells the rider when the dock was taken first', (tester) async {
    await pumpDetail(tester, client: FakeApiClient(docks: [dock], acceptReservations: false));

    await tapReserve(tester);

    expect(find.text('This dock is no longer available.'), findsOneWidget);
  });

  testWidgets('tells the rider when the reservation could not be sent', (tester) async {
    await pumpDetail(tester, client: FakeApiClient(docks: [dock], failReserve: true));

    await tapReserve(tester);

    expect(find.text("Couldn't reserve the dock. Check your connection and try again."), findsOneWidget);
  });

  testWidgets('tells the rider when the reservation could not be confirmed', (tester) async {
    await pumpDetail(tester, client: FakeApiClient(docks: [dock], reserveTimesOut: true));

    await tapReserve(tester);

    expect(
      find.text("We couldn't confirm the reservation. Check the dock before trying again."),
      findsOneWidget,
    );
  });

  testWidgets('shows the dock as the station reports it', (tester) async {
    final client = await pumpDetail(tester);

    client.emitUpdate(dock.copyWith(reservedCount: 3));
    await tester.pump();

    expect(find.text('3 of 4 reserved'), findsOneWidget);
  });

  testWidgets('shows its own reservation once it is held', (tester) async {
    await pumpDetail(tester);

    await tapReserve(tester);

    expect(find.text('Status: reserved'), findsOneWidget);
    expect(find.text('1 of 4 reserved'), findsOneWidget);
  });

  testWidgets('disables Reserve once the dock is no longer free', (tester) async {
    await pumpDetail(tester);

    await tapReserve(tester);

    final button = tester.widget<FilledButton>(find.byKey(const Key('reserve-button')));
    expect(button.onPressed, isNull);
  });
}
