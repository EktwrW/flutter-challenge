import 'package:bike_share/models/dock.dart';
import 'package:bike_share/screens/list_screen.dart';
import 'package:bike_share/state/dock_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  Dock dock(String id, {int bay = 1}) => Dock(
        id: id,
        stationRef: 'ST-01',
        bay: bay,
        status: DockStatus.free,
        capacity: 4,
        reservedCount: 0,
      );

  testWidgets('renders a row per available dock', (tester) async {
    final client = FakeApiClient(docks: [dock('d1', bay: 1), dock('d2', bay: 2)]);
    final controller = DockController(client: client, location: FakeLocationService());

    await tester.pumpWidget(MaterialApp(home: DockListScreen(controller: controller)));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('dock-row-d1')), findsOneWidget);
    expect(find.byKey(const Key('dock-row-d2')), findsOneWidget);
  });

  testWidgets('shows a spinner while the first load is in flight', (tester) async {
    final client = FakeApiClient(docks: [dock('d1')]);
    final controller = DockController(client: client, location: FakeLocationService());

    await tester.pumpWidget(MaterialApp(home: DockListScreen(controller: controller)));
    // One frame only: the load has not completed yet.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpAndSettle();
  });

  testWidgets('shows the docks while the location never answers', (tester) async {
    final client = FakeApiClient(docks: [dock('d1')]);
    final controller = DockController(
      client: client,
      location: FakeLocationService(neverAnswers: true),
    );

    await tester.pumpWidget(MaterialApp(home: DockListScreen(controller: controller)));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byKey(const Key('dock-row-d1')), findsOneWidget);
    await tester.pump(const Duration(minutes: 1)); // lets the location timeout fire
  });

  testWidgets('shows the docks when location permission is denied', (tester) async {
    final client = FakeApiClient(docks: [dock('d1')]);
    final controller = DockController(
      client: client,
      location: FakeLocationService(failWith: PlatformException(code: 'PERMISSION_DENIED')),
    );

    await tester.pumpWidget(MaterialApp(home: DockListScreen(controller: controller)));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('dock-row-d1')), findsOneWidget);
  });

  // Goes through the platform channel so the binding walks every lifecycle state in between.
  Future<void> switchAppsAndBack(WidgetTester tester) async {
    for (final state in [AppLifecycleState.paused, AppLifecycleState.resumed]) {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'flutter/lifecycle',
        const StringCodec().encodeMessage(state.toString()),
        (_) {},
      );
    }
    await tester.pumpAndSettle();
  }

  Future<FakeApiClient> pumpList(WidgetTester tester, FakeApiClient client) async {
    final controller = DockController(client: client, location: FakeLocationService());
    await tester.pumpWidget(MaterialApp(home: DockListScreen(controller: controller)));
    await tester.pumpAndSettle();
    return client;
  }

  testWidgets('offers a retry when the first load fails', (tester) async {
    final client = await pumpList(tester, FakeApiClient(docks: [dock('d1')], failFetch: true));
    expect(find.text("Couldn't load docks. Check your connection."), findsOneWidget);

    client.failFetch = false;
    await tester.tap(find.byKey(const Key('retry-button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('dock-row-d1')), findsOneWidget);
  });

  testWidgets('keeps the last docks when a refresh fails', (tester) async {
    final client = await pumpList(tester, FakeApiClient(docks: [dock('d1')]));
    client.failFetch = true;

    await switchAppsAndBack(tester);

    expect(find.byKey(const Key('dock-row-d1')), findsOneWidget);
    expect(find.text("Couldn't refresh. Showing the last known docks."), findsOneWidget);
  });

  testWidgets('refreshes when the rider comes back to the app', (tester) async {
    final client = await pumpList(tester, FakeApiClient(docks: [dock('d1')]));
    final before = client.fetchCalls;

    await switchAppsAndBack(tester);

    expect(client.fetchCalls, before + 1);
  });

  testWidgets('says so when no dock has space', (tester) async {
    const occupied = Dock(
      id: 'd1',
      stationRef: 'ST-01',
      bay: 1,
      status: DockStatus.occupied,
      capacity: 4,
      reservedCount: 0,
    );
    await pumpList(tester, FakeApiClient(docks: [occupied]));

    expect(find.text('No docks with space right now.'), findsOneWidget);
  });

  testWidgets('builds only the rows on screen for several hundred docks', (tester) async {
    await pumpList(tester, FakeApiClient(docks: [for (var i = 0; i < 600; i++) dock('d$i', bay: i)]));

    expect(find.byType(ListTile, skipOffstage: false).evaluate().length, lessThan(50));
  });

  testWidgets('closing the list screen lets go of the update stream', (tester) async {
    final client = FakeApiClient(docks: [dock('d1')]);
    final controller = DockController(client: client, location: FakeLocationService());
    await tester.pumpWidget(MaterialApp(home: DockListScreen(controller: controller)));
    await tester.pumpAndSettle();
    expect(client.hasUpdateListeners, isTrue);

    await tester.pumpWidget(const SizedBox());

    expect(client.hasUpdateListeners, isFalse);
  });

  testWidgets('closing the detail screen mid-reservation still tells the rider', (tester) async {
    final client = FakeApiClient(docks: [dock('d1')], reserveDelay: const Duration(seconds: 2));
    final controller = DockController(client: client, location: FakeLocationService());
    await tester.pumpWidget(MaterialApp(home: DockListScreen(controller: controller)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dock-row-d1')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('reserve-button')));
    await tester.pump();
    await tester.pageBack();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.text('Dock held for 15 minutes.'), findsOneWidget);
    expect(client.hasUpdateListeners, isTrue);

    await tester.pumpWidget(const SizedBox());
    expect(client.hasUpdateListeners, isFalse);
  });
}
