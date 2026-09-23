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
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    widget.controller.listen();
    widget.controller.load();
    // A reservation's answer can be lost while the rider is in another app.
    _lifecycle = AppLifecycleListener(onResume: widget.controller.load);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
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
          final controller = widget.controller;
          final docks = controller.availableSortedByPressure();
          if (controller.loading && docks.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (controller.loadFailed && controller.docks.isEmpty) {
            return _LoadError(onRetry: controller.load);
          }
          return Column(
            children: [
              if (controller.loadFailed)
                MaterialBanner(
                  content: const Text("Couldn't refresh. Showing the last known docks."),
                  actions: [
                    TextButton(
                      key: const Key('retry-button'),
                      onPressed: controller.load,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              Expanded(
                child: docks.isEmpty
                    ? const Center(child: Text('No docks with space right now.'))
                    : SingleChildScrollView(
                        child: Column(
                          children: [
                            for (final dock in docks)
                              _DockRow(
                                dock: dock,
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        DockDetailScreen(controller: controller, dock: dock),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text("Couldn't load docks. Check your connection."),
          const SizedBox(height: 12),
          FilledButton.tonal(
            key: const Key('retry-button'),
            onPressed: onRetry,
            child: const Text('Try again'),
          ),
        ],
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
