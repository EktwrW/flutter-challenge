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
