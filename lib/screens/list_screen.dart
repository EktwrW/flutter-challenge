import 'package:flutter/material.dart';

import '../models/dock.dart';
import '../state/dock_controller.dart';
import 'detail_screen.dart';

class DockListScreen extends StatefulWidget {
  const DockListScreen({super.key, required this.controller});

  final DockController controller;

  @override
  State<DockListScreen> createState() => _DockListScreenState();
}

class _DockListScreenState extends State<DockListScreen> {
  @override
  void initState() {
    super.initState();
    widget.controller.listen();
    widget.controller.load();
  }

  @override
  void dispose() {
    widget.controller.stopListening();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Docks')),
      body: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final docks = widget.controller.availableSortedByPressure();
          if (widget.controller.loading && docks.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          return SingleChildScrollView(
            child: Column(
              children: [
                for (final dock in docks)
                  _DockRow(
                    dock: dock,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => DockDetailScreen(
                          controller: widget.controller,
                          dock: dock,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DockRow extends StatelessWidget {
  const _DockRow({required this.dock, required this.onTap});

  final Dock dock;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: Key('dock-row-${dock.id}'),
      title: Text('${dock.stationRef} · bay ${dock.bay}'),
      subtitle: Text('${dock.reservedCount}/${dock.capacity} reserved'),
      trailing: Text(dock.status.name),
      onTap: onTap,
    );
  }
}
