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

  test('availableSortedByPressure puts the busiest station first', () async {
    final client = FakeApiClient(docks: [
      dock('quiet', station: 'ST-QUIET', reserved: 0, capacity: 4),
      dock('busy', station: 'ST-BUSY', reserved: 3, capacity: 4),
    ]);
    final controller = DockController(client: client, location: FakeLocationService());

    await controller.load();

    expect(controller.availableSortedByPressure().first.id, 'busy');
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
}
