import 'dart:typed_data';

import 'package:sqflite/sqflite.dart';

import '../models/visit.dart';

/// The controller can use SQLite on the phone or an in-memory store in tests.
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
      version: 2,
      // Preserve the original queue when upgrading installations without photos.
      onUpgrade: (db, oldVersion, _) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE visits ADD COLUMN photo BLOB');
          await db.execute('ALTER TABLE received ADD COLUMN photo BLOB');
        }
      },
      onCreate: (db, _) async {
        const fields =
            'id INTEGER PRIMARY KEY, shop TEXT NOT NULL, outcome TEXT NOT NULL, note TEXT NOT NULL, time INTEGER NOT NULL, photo BLOB';
        await db.execute(
          'CREATE TABLE visits ($fields, synced INTEGER NOT NULL DEFAULT 0)',
        );
        await db.execute('CREATE TABLE received ($fields)');
      },
    );
    return LocalStore(db);
  }

  /// Read metadata first so years of photos never sit in the list's memory.
  @override
  Future<List<Visit>> load() async {
    final rows = await db.rawQuery(
      'SELECT id, shop, outcome, note, time, synced, photo IS NOT NULL AS hasPhoto '
      'FROM visits ORDER BY time DESC, id DESC',
    );
    return rows.map(_restore).toList();
  }

  Visit _restore(Map<String, Object?> row) {
    final id = row['id'] as int;
    return Visit.read(
      row,
      readPhoto: row['hasPhoto'] == 1 ? () => _photo(id) : null,
    );
  }

  Future<Uint8List> _photo(int id) async {
    final rows = await db.query(
      'visits',
      columns: ['photo'],
      where: 'id = ?',
      whereArgs: [id],
    );
    return rows.single['photo'] as Uint8List;
  }

  /// A single insert commits the visit, pending flag and optional photo together.
  @override
  Future<Visit> insert(Visit visit) async {
    final bytes = await visit.readPhoto?.call();
    final id = await db.insert('visits', {...visit.fields, 'photo': bytes});
    return _restore({
      ...visit.fields,
      'id': id,
      'hasPhoto': bytes == null ? 0 : 1,
    });
  }

  /// Only mark a row synced after the stub accepts the entire visit.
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
      'photo': await visit.readPhoto?.call(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
