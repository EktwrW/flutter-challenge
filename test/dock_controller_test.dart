import 'package:bike_share/config.dart';
import 'package:bike_share/models/dock.dart';
import 'package:bike_share/state/dock_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  Dock dock(String id, {String station = 'ST-01', int bay = 1, int reserved = 0, int capacity = 4}) {
    return Dock(
      id: id,
      stationRef: station,
      bay: bay,
      status: DockStatus.free,
      capacity: capacity,
      reservedCount: reserved,
    );
  }

  test('load fills the dock list', () async {
    final client = FakeApiClient(docks: [dock('d1'), dock('d2')]);
    final controller = DockController(client: client, location: FakeLocationService());

    await controller.load();

    expect(controller.docks, hasLength(2));
    expect(controller.loading, isFalse);
  });

  testWidgets('load stops waiting for a location that never answers', (tester) async {
    final controller = DockController(
      client: FakeApiClient(docks: [dock('d1')]),
      location: FakeLocationService(neverAnswers: true),
    );
    var finished = false;

    controller.load().then((_) => finished = true);
    await tester.pump(const Duration(minutes: 1));

    expect(finished, isTrue);
    expect(controller.docks, hasLength(1));
  });

  test('availableSortedByPressure puts the busiest station first', () async {
    final client = FakeApiClient(docks: [
      dock('quiet', station: 'ST-QUIET', reserved: 0, capacity: 4),
      dock('busy', station: 'ST-BUSY', reserved: 3, capacity: 4),
    ]);
    final controller = DockController(client: client, location: FakeLocationService());

    await controller.load();

    expect(controller.availableSortedByPressure().first.id, 'busy');
  });

  group('with several hundred docks', () {
    final docks = [
      for (var i = 0; i < 600; i++)
        dock('d$i', station: 'ST-${i % 60}', bay: i, reserved: i % 4, capacity: 4),
    ];

    test('sorts once per change, not once per frame', () async {
      final client = FakeApiClient(docks: docks);
      final controller = DockController(client: client, location: FakeLocationService())..listen();
      await controller.load();

      final sorted = controller.availableSortedByPressure();
      expect(controller.availableSortedByPressure(), same(sorted));

      client.emitUpdate(dock('d1', station: 'ST-1', bay: 1, reserved: 0, capacity: 4));
      await Future<void>.delayed(Duration.zero);
      expect(controller.availableSortedByPressure(), isNot(same(sorted)));
    });

    test('puts the busiest stations first, then orders by station and bay', () async {
      final controller = DockController(client: FakeApiClient(docks: docks), location: FakeLocationService());
      await controller.load();

      int pressure(String station) {
        final atStation = docks.where((dock) => dock.stationRef == station);
        final used = atStation.fold(0, (sum, dock) => sum + dock.reservedCount);
        final total = atStation.fold(0, (sum, dock) => sum + dock.capacity);
        return 100 * used ~/ total;
      }

      final expected = docks.where((dock) => dock.isFree).toList()
        ..sort((a, b) {
          final byPressure = pressure(b.stationRef).compareTo(pressure(a.stationRef));
          if (byPressure != 0) return byPressure;
          final byStation = a.stationRef.compareTo(b.stationRef);
          return byStation != 0 ? byStation : a.bay.compareTo(b.bay);
        });
      expect(controller.availableSortedByPressure().map((dock) => dock.id), expected.map((dock) => dock.id));
    });
  });

  test('reserve marks the dock reserved', () async {
    final client = FakeApiClient(docks: [dock('d1')]);
    final controller = DockController(client: client, location: FakeLocationService());
    await controller.load();

    await controller.reserve('d1', 15);

    expect(controller.docks.single.status, DockStatus.reserved);
    expect(client.reserveCalls, 1);
  });

  test('reserve refuses a hold outside the configured range', () async {
    final client = FakeApiClient(docks: [dock('d1')]);
    final controller = DockController(client: client, location: FakeLocationService());
    await controller.load();

    await controller.reserve('d1', Config.holdMin - 1);
    await controller.reserve('d1', Config.holdMax + 1);

    expect(client.reserveCalls, 0);
    expect(controller.docks.single.status, DockStatus.free);
  });

  group('on a slow connection', () {
    Future<(FakeApiClient, DockController)> loaded(List<Dock> docks) async {
      final client = FakeApiClient(docks: docks, reserveDelay: const Duration(milliseconds: 200));
      final controller = DockController(client: client, location: FakeLocationService());
      await controller.load();
      return (client, controller);
    }

    test('overlapping reserves for one dock send one request', () async {
      final (client, controller) = await loaded([dock('d1', capacity: 1)]);

      final outcomes = await Future.wait([controller.reserve('d1', 15), controller.reserve('d1', 15)]);

      expect(outcomes, [ReservationOutcome.reserved, ReservationOutcome.inFlight]);
      expect(client.reserveCalls, 1);
      expect(controller.docks.single.reservedCount, 1);
    });

    test('a push that lands mid-flight is not counted twice', () async {
      final (client, controller) = await loaded([dock('d1', capacity: 2)]);
      controller.listen();

      final pending = controller.reserve('d1', 15);
      client.emitUpdate(dock('d1', capacity: 2, reserved: 1));
      await pending;

      expect(controller.docks.single.reservedCount, 1);
    });

    test('reserving one dock does not block another', () async {
      final (client, controller) = await loaded([dock('d1'), dock('d2')]);

      await Future.wait([controller.reserve('d1', 15), controller.reserve('d2', 15)]);

      expect(client.reserveCalls, 2);
    });

    test('a rejected reservation leaves the dock free', () async {
      final (client, controller) = await loaded([dock('d1')]);
      client.acceptReservations = false;

      final outcome = await controller.reserve('d1', 15);

      expect(outcome, ReservationOutcome.unavailable);
      expect(controller.docks.single.status, DockStatus.free);
      expect(controller.reserving, isFalse);
    });

    test('a conflict from the server means the dock was taken', () async {
      final (client, controller) = await loaded([dock('d1')]);
      client
        ..failReserve = true
        ..failReserveStatus = 409;

      expect(await controller.reserve('d1', 15), ReservationOutcome.unavailable);
    });

    test('a failed reservation can be retried', () async {
      final (client, controller) = await loaded([dock('d1')]);
      client.failReserve = true;
      final failed = await controller.reserve('d1', 15);

      client.failReserve = false;
      final retried = await controller.reserve('d1', 15);

      expect((failed, retried), (ReservationOutcome.failed, ReservationOutcome.reserved));
      expect(client.reserveCalls, 2);
      expect(controller.docks.single.status, DockStatus.reserved);
    });
  });

  test('a failed refresh keeps the last docks and says so', () async {
    final client = FakeApiClient(docks: [dock('d1')]);
    final controller = DockController(client: client, location: FakeLocationService());
    await controller.load();

    client.failFetch = true;
    await controller.load();
    expect((controller.docks.length, controller.loadFailed), (1, true));

    client.failFetch = false;
    await controller.load();
    expect(controller.loadFailed, isFalse);
  });

  test('an unconfirmed reservation refreshes the docks', () async {
    final client = FakeApiClient(docks: [dock('d1')], reserveTimesOut: true);
    final controller = DockController(client: client, location: FakeLocationService());
    await controller.load();

    final outcome = await controller.reserve('d1', 15);

    expect(outcome, ReservationOutcome.unconfirmed);
    expect(client.fetchCalls, 2);
  });

  test('dispose lets go of the stream and ignores answers that arrive later', () async {
    final client = FakeApiClient(docks: [dock('d1')]);
    final controller = DockController(client: client, location: FakeLocationService())..listen();

    final loading = controller.load();
    controller.dispose();
    client.emitUpdate(dock('d1', reserved: 1));
    await loading;

    expect(client.hasUpdateListeners, isFalse);
  });
}
