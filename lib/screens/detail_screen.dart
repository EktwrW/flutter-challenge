import 'package:flutter/material.dart';

import '../config.dart';
import '../models/dock.dart';
import '../models/hold_minutes.dart';
import '../state/dock_controller.dart';

class DockDetailScreen extends StatefulWidget {
  const DockDetailScreen({super.key, required this.controller, required this.dock});

  final DockController controller;
  final Dock dock;

  @override
  State<DockDetailScreen> createState() => _DockDetailScreenState();
}

class _DockDetailScreenState extends State<DockDetailScreen> {
  final _minutes = TextEditingController(text: '${Config.holdMinutes}');
  String? _holdError;

  @override
  void initState() {
    super.initState();
    widget.controller.listen();
  }

  @override
  void dispose() {
    widget.controller.stopListening();
    _minutes.dispose();
    super.dispose();
  }

  Future<void> _reserve() async {
    if (parseHoldMinutes(_minutes.text) case final minutes?) {
      // Taken before the await: the rider may leave this screen before the answer arrives.
      final messenger = ScaffoldMessenger.of(context);
      final outcome = await widget.controller.reserve(widget.dock.id, minutes);
      if (_messageFor(outcome, minutes) case final message?) {
        messenger.showSnackBar(SnackBar(content: Text(message)));
      }
    } else {
      setState(() => _holdError = holdMinutesError);
    }
  }

  String? _messageFor(ReservationOutcome outcome, int minutes) => switch (outcome) {
        .reserved => 'Dock held for $minutes minutes.',
        .unavailable => 'This dock is no longer available.',
        .failed => "Couldn't reserve the dock. Check your connection and try again.",
        .unconfirmed => "We couldn't confirm the reservation. Check the dock before trying again.",
        .inFlight || .invalidHold => null,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.dock.stationRef)),
      body: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final dock = widget.controller.dockById(widget.dock.id) ?? widget.dock;
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Bay ${dock.bay}'),
                Text('Status: ${dock.status.name}'),
                Text('${dock.reservedCount} of ${dock.capacity} reserved'),
                const SizedBox(height: 16),
                TextField(
                  key: const Key('minutes-field'),
                  controller: _minutes,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Hold for (minutes)',
                    errorText: _holdError,
                    errorMaxLines: 2,
                  ),
                  onChanged: (_) {
                    if (_holdError != null) setState(() => _holdError = null);
                  },
                ),
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('reserve-button'),
                  onPressed: widget.controller.isReserving(widget.dock.id) ? null : _reserve,
                  child: widget.controller.isReserving(widget.dock.id)
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Reserve'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
