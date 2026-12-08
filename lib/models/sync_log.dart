/// Audit entry capturing a timetable sync operation.
class SyncLog {
  const SyncLog({
    this.id,
    required this.provider,
    required this.status,
    required this.entriesImported,
    required this.entriesUpdated,
    required this.message,
    required this.syncedAt,
  });

  final int? id;
  final String provider;
  final String status;
  final int entriesImported;
  final int entriesUpdated;
  final String message;
  final DateTime syncedAt;

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'provider': provider,
      'status': status,
      'entries_imported': entriesImported,
      'entries_updated': entriesUpdated,
      'message': message,
      'synced_at': syncedAt.toIso8601String(),
    };
  }

  factory SyncLog.fromMap(Map<String, Object?> map) {
    return SyncLog(
      id: map['id'] as int?,
      provider: map['provider'] as String,
      status: map['status'] as String,
      entriesImported: (map['entries_imported'] as int?) ?? 0,
      entriesUpdated: (map['entries_updated'] as int?) ?? 0,
      message: (map['message'] as String?) ?? '',
      syncedAt: DateTime.parse(map['synced_at'] as String),
    );
  }
}

