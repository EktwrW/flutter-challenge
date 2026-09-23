import 'package:flutter/material.dart';

/// How full a dock is, as a thin rounded bar.
class CapacityBar extends StatelessWidget {
  const CapacityBar({super.key, required this.used, required this.capacity});

  final int used;
  final int capacity;

  @override
  Widget build(BuildContext context) {
    return LinearProgressIndicator(
      value: capacity == 0 ? 0 : used / capacity,
      minHeight: 6,
      borderRadius: BorderRadius.circular(3),
    );
  }
}
