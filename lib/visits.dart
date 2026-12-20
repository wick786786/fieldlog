import 'dart:typed_data';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

enum Outcome {
  order('Order placed'),
  followUp('Follow up'),
  noOrder('No order'),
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
    String? id,
    this.synced = false,
    this.hasPhoto = false,
  }) : id = id ?? const Uuid().v4();

  final String id, shop, note;
  final Outcome outcome;
  final DateTime time;
  final bool synced, hasPhoto;

  Map<String, Object> get payload => {
    'id': id,
    'shop': shop,
    'note': note,
    'outcome': outcome.name,
    'stamp': time.millisecondsSinceEpoch,
  };

  factory Visit.read(Map<String, Object?> row) => Visit(
    row['shop'] as String,
    Outcome.values.byName(row['outcome'] as String),
    row['note'] as String,
    DateTime.fromMillisecondsSinceEpoch(row['stamp'] as int),
    id: row['id'] as String,
    synced: row['synced'] == 1,
    hasPhoto: row['hasPhoto'] == 1,
  );
}

class VisitStore {
  VisitStore._(this.db);
  final Database db;

  static Future<VisitStore> open(DatabaseFactory factory, String path) async {
    final db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 2,
        onUpgrade: (db, old, _) async {
          if (old < 2) {
            await db.execute('ALTER TABLE visits ADD COLUMN photo BLOB');
            await db.execute('ALTER TABLE mock_server ADD COLUMN photo BLOB');
          }
        },
        onCreate: (db, _) async {
          const fields =
              'id TEXT PRIMARY KEY, shop TEXT NOT NULL, note TEXT NOT NULL, outcome TEXT NOT NULL, stamp INTEGER NOT NULL, photo BLOB';
          await db.execute('CREATE TABLE visits ($fields, synced INTEGER NOT NULL DEFAULT 0)');
          await db.execute('CREATE INDEX queue ON visits(synced, stamp)');
          await db.execute('CREATE INDEX days ON visits(stamp)');
          await db.execute('CREATE TABLE mock_server ($fields)');
        },
      ),
    );
    return VisitStore._(db);
  }

  // Avoid loading a day's worth of image bytes for each list refresh.
  static const summary = [
    'id',
    'shop',
    'note',
    'outcome',
    'stamp',
    'synced',
    'photo IS NOT NULL AS hasPhoto',
  ];

  Future<Uint8List?> photo(String id) async {
    final rows = await db.query('visits', columns: ['photo'], where: 'id = ?', whereArgs: [id]);
    return rows.single['photo'] as Uint8List?;
  }

  Future<void> save(Visit visit, {Uint8List? photo}) async {
    await db.insert('visits', {...visit.payload, 'photo': photo});
  }

  Future<List<Visit>> onDay(DateTime local) async {
    final start = DateTime(local.year, local.month, local.day);
    final end = DateTime(local.year, local.month, local.day + 1);
    final rows = await db.query(
      'visits',
      columns: summary,
      where: 'stamp >= ? AND stamp < ?',
      whereArgs: [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
      orderBy: 'stamp DESC',
    );
    return rows.map(Visit.read).toList();
  }

  Future<int> pendingCount() async =>
      Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM visits WHERE synced = 0'))!;

  Future<List<Visit>> pending() async => (await db.query(
    'visits',
    columns: summary,
    where: 'synced = 0',
    orderBy: 'stamp',
  )).map(Visit.read).toList();

  Future<void> acknowledge(String id) async {
    await db.update('visits', {'synced': 1}, where: 'id = ?', whereArgs: [id]);
  }

  // Replaying a request after a lost acknowledgement is safe.
  Future<void> mockUpload(Visit visit) async {
    await Future<void>.delayed(const Duration(milliseconds: 750));
    final bytes = await photo(visit.id);
    if (visit.hasPhoto && bytes == null) throw StateError('Missing shop photo');
    await db.insert('mock_server', {
      ...visit.payload,
      'photo': bytes,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }
}
