import 'package:flutter/material.dart';

import 'state/dock_controller.dart';
import 'screens/list_screen.dart';
import 'theme.dart';

void main() {
  runApp(const BikeShareApp());
}

class BikeShareApp extends StatefulWidget {
  const BikeShareApp({super.key});

  @override
  State<BikeShareApp> createState() => _BikeShareAppState();
}

class _BikeShareAppState extends State<BikeShareApp> {
  final DockController _controller = DockController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bike Share',
      theme: appTheme(.light),
      darkTheme: appTheme(.dark),
      home: DockListScreen(controller: _controller),
    );
  }
}
