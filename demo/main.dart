import 'dart:async';

import 'package:bike_share/models/dock.dart';
import 'package:bike_share/screens/list_screen.dart';
import 'package:bike_share/state/dock_controller.dart';
import 'package:bike_share/theme.dart';
import 'package:flutter/material.dart';

import '../test/fakes.dart';

/// The app on in-memory data, for trying it without a backend: `flutter run -t demo/main.dart`.
void main() {
  final client = FakeApiClient(
    docks: [
      for (var i = 0; i < 40; i++)
        Dock(
          id: 'd$i',
          stationRef: 'ST-${(i % 6 + 1).toString().padLeft(2, '0')}',
          bay: i ~/ 6 + 1,
          status: .free,
          capacity: 4,
          reservedCount: (i * 7) % 4,
        ),
    ],
    reserveDelay: const Duration(milliseconds: 800),
  );
  final controller = DockController(client: client, location: FakeLocationService());

  // Stands in for the station controllers pushing a change every few seconds.
  Timer.periodic(const Duration(seconds: 4), (timer) {
    if (controller.docks.isEmpty) return;
    final dock = controller.docks[timer.tick % controller.docks.length];
    client.emitUpdate(dock.copyWith(reservedCount: (dock.reservedCount + 1) % (dock.capacity + 1)));
  });

  runApp(
    MaterialApp(
      title: 'Bike Share (demo)',
      theme: appTheme(.light),
      darkTheme: appTheme(.dark),
      home: DockListScreen(controller: controller),
    ),
  );
}
