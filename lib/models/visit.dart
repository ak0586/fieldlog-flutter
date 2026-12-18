import 'dart:typed_data';

/// A saved visit reads its photo on demand. A draft returns the selected bytes.
typedef ReadPhoto = Future<Uint8List> Function();

/// Stable enum names go into SQLite. Labels can change independently.
enum Outcome {
  order('Order placed'),
  followUp('Follow up'),
  declined('No order'),
  closed('Shop closed');

  const Outcome(this.label);
  final String label;
}

/// A shop visit starts without an ID and becomes pending on insertion.
class Visit {
  Visit(
    this.shop,
    this.outcome,
    this.note,
    this.time, {
    this.id,
    this.readPhoto,
    this.synced = false,
  });
  final int? id;
  final ReadPhoto? readPhoto;
  final String shop, note;
  final Outcome outcome;
  final DateTime time;
  bool synced;

  /// Metadata shared by drafts and persisted visits.
  Map<String, Object> get fields => {
    'shop': shop,
    'outcome': outcome.name,
    'note': note,
    'time': time.millisecondsSinceEpoch,
  };

  factory Visit.read(Map<String, Object?> row, {ReadPhoto? readPhoto}) => Visit(
    row['shop'] as String,
    Outcome.values.byName(row['outcome'] as String),
    row['note'] as String,
    DateTime.fromMillisecondsSinceEpoch(row['time'] as int),
    readPhoto: readPhoto,
    id: row['id'] as int,
    synced: row['synced'] == 1,
  );
}
