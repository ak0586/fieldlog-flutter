import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

enum Outcome {
  order('Order placed'),
  followUp('Follow up'),
  declined('No order'),
  closed('Shop closed');

  const Outcome(this.label);
  final String label;
}

class Visit {
  Visit(
    this.shop,
    this.outcome,
    this.note,
    this.time, {
    this.id,
    this.synced = false,
  });
  final int? id;
  final String shop, note;
  final Outcome outcome;
  final DateTime time;
  bool synced;

  Map<String, Object> get fields => {
    'shop': shop,
    'outcome': outcome.name,
    'note': note,
    'time': time.millisecondsSinceEpoch,
  };

  factory Visit.read(Map<String, Object?> row) => Visit(
    row['shop'] as String,
    Outcome.values.byName(row['outcome'] as String),
    row['note'] as String,
    DateTime.fromMillisecondsSinceEpoch(row['time'] as int),
    id: row['id'] as int,
    synced: row['synced'] == 1,
  );
}

abstract interface class VisitStore {
  Future<List<Visit>> load();
  Future<Visit> insert(Visit visit);
  Future<void> acknowledge(int id);
}

class LocalStore implements VisitStore {
  LocalStore(this.db);
  final Database db;

  static Future<LocalStore> open() async {
    final db = await openDatabase(
      'fieldlog.db',
      version: 1,
      onCreate: (db, _) async {
        const fields =
            'id INTEGER PRIMARY KEY, shop TEXT NOT NULL, outcome TEXT NOT NULL, note TEXT NOT NULL, time INTEGER NOT NULL';
        await db.execute(
          'CREATE TABLE visits ($fields, synced INTEGER NOT NULL DEFAULT 0)',
        );
        await db.execute('CREATE TABLE received ($fields)');
      },
    );
    return LocalStore(db);
  }

  @override
  Future<List<Visit>> load() async => (await db.query(
    'visits',
    orderBy: 'time DESC, id DESC',
  )).map(Visit.read).toList();

  @override
  Future<Visit> insert(Visit visit) async {
    final id = await db.insert('visits', visit.fields);
    return Visit.read({...visit.fields, 'id': id});
  }

  @override
  Future<void> acknowledge(int id) async {
    await db.update('visits', {'synced': 1}, where: 'id = ?', whereArgs: [id]);
  }

  // Simulate an idempotent endpoint. A crash before acknowledgement can
  // replay this request without creating a second receipt.
  Future<void> sendToStub(Visit visit) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    await db.insert('received', {
      'id': visit.id,
      ...visit.fields,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}

class VisitLog extends ChangeNotifier {
  VisitLog(this.store, this.send);
  final VisitStore store;
  final Future<void> Function(Visit) send;
  List<Visit> visits = [];
  bool connected = false,
      simulateFailure = false,
      syncing = false,
      failed = false;
  Timer? _retry;
  int _delay = 5;
  bool _disposed = false;

  int get pending => visits.where((v) => !v.synced).length;

  Future<void> load() async {
    visits = await store.load();
    _changed();
    unawaited(sync());
  }

  Future<void> save(Visit draft) async {
    final saved = await store.insert(draft);
    visits.insert(0, saved);
    _changed();
    unawaited(sync());
  }

  void network(bool available) {
    connected = available;
    _changed();
    if (available) unawaited(sync());
  }

  void toggleFailure() {
    simulateFailure = !simulateFailure;
    _changed();
    unawaited(sync());
  }

  Future<void> sync() async {
    if (_disposed || syncing || !connected || pending == 0) return;
    _retry?.cancel();
    syncing = true;
    failed = false;
    _changed();
    // Snapshot so a save during upload cannot invalidate the iterator.
    final batch = visits.where((v) => !v.synced).toList().reversed;
    for (final visit in batch) {
      if (!connected || _disposed) break;
      try {
        if (simulateFailure) throw StateError('Stub unavailable');
        await send(visit).timeout(const Duration(seconds: 10));
        await store.acknowledge(visit.id!);
        visit.synced = true;
        _changed();
      } catch (_) {
        failed = true;
        break;
      }
    }
    syncing = false;
    if (!_disposed && connected && pending > 0) {
      _retry = Timer(Duration(seconds: failed ? _delay : 0), sync);
      if (failed) _delay = (_delay * 2).clamp(5, 60);
    } else {
      _delay = 5;
    }
    _changed();
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _retry?.cancel();
    super.dispose();
  }
}
