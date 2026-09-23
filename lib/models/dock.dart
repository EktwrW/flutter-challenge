enum DockStatus { free, reserved, occupied, faulted }

class Dock {
  const Dock({
    required this.id,
    required this.stationRef,
    required this.bay,
    required this.status,
    required this.capacity,
    required this.reservedCount,
  });

  final String id;
  final String stationRef;
  final int bay;
  final DockStatus status;

  /// Bikes this dock can hold. Reservations must not exceed it.
  final int capacity;
  final int reservedCount;

  bool get isFree => status == DockStatus.free && reservedCount < capacity;

  factory Dock.fromJson(Map<String, dynamic> json) {
    return Dock(
      id: json['id'] as String,
      stationRef: json['station_ref'] as String,
      bay: json['bay'] as int,
      status: DockStatus.values.firstWhere(
        (value) => value.name == json['status'],
        orElse: () => DockStatus.faulted,
      ),
      capacity: json['capacity'] as int,
      reservedCount: json['reserved_count'] as int,
    );
  }

  Dock copyWith({DockStatus? status, int? reservedCount}) {
    return Dock(
      id: id,
      stationRef: stationRef,
      bay: bay,
      status: status ?? this.status,
      capacity: capacity,
      reservedCount: reservedCount ?? this.reservedCount,
    );
  }
}

class ReservationResult {
  const ReservationResult({required this.id, required this.accepted});

  final String id;
  final bool accepted;

  factory ReservationResult.fromJson(Map<String, dynamic> json) {
    return ReservationResult(
      id: json['id'] as String,
      accepted: json['accepted'] as bool,
    );
  }
}
