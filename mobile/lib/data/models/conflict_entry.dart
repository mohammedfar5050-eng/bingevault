/// A record of a sync conflict and how it was resolved, shown in the Sync Center.
enum ConflictResolution {
  localWins('Your offline edit was newer and was kept'),
  serverWins('A newer change from another device was kept'),
  serverDeleted('Deleted on another device, so your edit was discarded');

  const ConflictResolution(this.description);
  final String description;
}

class ConflictEntry {
  const ConflictEntry({
    required this.entity,
    required this.recordId,
    required this.label,
    required this.resolution,
    required this.at,
  });

  final String entity; // titles / sessions / plans
  final String recordId;
  final String label;
  final ConflictResolution resolution;
  final DateTime at;

  factory ConflictEntry.fromMap(Map<String, dynamic> m) => ConflictEntry(
        entity: m['entity'] as String,
        recordId: m['record_id'] as String,
        label: m['label'] as String,
        resolution: ConflictResolution.values.byName(m['resolution'] as String),
        at: DateTime.parse(m['at'] as String),
      );

  Map<String, dynamic> toMap() => {
        'entity': entity,
        'record_id': recordId,
        'label': label,
        'resolution': resolution.name,
        'at': at.toIso8601String(),
      };
}
