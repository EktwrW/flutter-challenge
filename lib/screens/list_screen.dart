import 'package:flutter/material.dart';

import '../models/dock.dart';
import '../state/dock_controller.dart';
import '../widgets/capacity_bar.dart';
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
            return _Message(
              icon: Icons.cloud_off_outlined,
              text: "Couldn't load docks. Check your connection.",
              action: FilledButton.tonal(
                key: const Key('retry-button'),
                onPressed: controller.load,
                child: const Text('Try again'),
              ),
            );
          }
          return Column(
            children: [
              if (controller.loadFailed)
                MaterialBanner(
                  leading: const Icon(Icons.sync_problem_outlined),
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
                child: RefreshIndicator(
                  onRefresh: controller.load,
                  child: docks.isEmpty
                      ? ListView(
                          children: const [
                            _Message(
                              icon: Icons.pedal_bike_outlined,
                              text: 'No docks with space right now.',
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: docks.length,
                          itemBuilder: (context, index) => _DockRow(
                            dock: docks[index],
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    DockDetailScreen(controller: controller, dock: docks[index]),
                              ),
                            ),
                          ),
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

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: theme.colorScheme.outline),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
            if (action case final action?) ...[const SizedBox(height: 16), action],
          ],
        ),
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
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        key: Key('dock-row-${dock.id}'),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          foregroundColor: theme.colorScheme.onPrimaryContainer,
          child: const Icon(Icons.pedal_bike_outlined),
        ),
        title: Text('${dock.stationRef} · bay ${dock.bay}'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${dock.reservedCount}/${dock.capacity} reserved'),
            const SizedBox(height: 6),
            CapacityBar(used: dock.reservedCount, capacity: dock.capacity),
          ],
        ),
        trailing: Text(
          dock.status.name,
          style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
        ),
        onTap: onTap,
      ),
    );
  }
}
