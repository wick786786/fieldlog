import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';

import 'package:image_picker/image_picker.dart';
import 'package:fieldlog/shop_photo.dart';

import 'package:fieldlog/main.dart';
import 'package:fieldlog/visit_controller.dart';
import 'package:fieldlog/visits.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late VisitStore store;
  late String path;
  final visit = Visit('Lake Market', Outcome.order, '12 cartons', DateTime.now());
  setUp(() async {
    path = '${Directory.systemTemp.createTempSync().path}/test.db';
    store = await VisitStore.open(databaseFactoryFfi, path);
  });
  tearDown(() async {
    await Get.delete<VisitController>();
    await store.db.close();
    Directory(path).parent.deleteSync(recursive: true);
  });

  test('reopen preserves unsent visits and excludes midnight of next day', () async {
    final yesterday = Visit('Mill', Outcome.closed, '', DateTime(2025, 2, 3, 23, 59));
    await store.save(yesterday);
    await store.save(Visit('Bakery', Outcome.noOrder, '', DateTime(2025, 2, 4)));
    await store.db.close();
    store = await VisitStore.open(databaseFactoryFfi, path);
    expect((await store.onDay(yesterday.time)).single.id, yesterday.id);
    expect(await store.pending(), hasLength(2));
  });

  test('v1 upgrade keeps pending visits and existing acknowledgements', () async {
    await store.db.close();
    await databaseFactoryFfi.deleteDatabase(path);
    final old = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          const fields = 'id TEXT PRIMARY KEY, shop TEXT, note TEXT, outcome TEXT, stamp INTEGER';
          await db.execute('CREATE TABLE visits ($fields, synced INTEGER DEFAULT 0)');
          await db.execute('CREATE TABLE mock_server ($fields)');
        },
      ),
    );
    await old.insert('visits', visit.payload);
    final done = Visit('West Market', Outcome.order, '', DateTime.now());
    await old.insert('visits', {...done.payload, 'synced': 1});
    await old.insert('mock_server', done.payload);
    await old.close();
    store = await VisitStore.open(databaseFactoryFfi, path);
    expect((await store.pending()).single.id, visit.id);
    expect(await store.photo(visit.id), isNull);
    await store.mockUpload(visit);
    expect(await store.db.query('mock_server'), hasLength(2));
  });

  test('photo survives offline reopen, failed upload and retry byte for byte', () async {
    final bytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    );
    final image = await readPhoto(XFile.fromData(bytes, mimeType: 'image/png'));
    await store.save(visit, photo: image);
    await store.db.close();
    store = await VisitStore.open(databaseFactoryFfi, path);
    expect((await store.onDay(visit.time)).single.hasPhoto, isTrue);
    expect(await store.photo(visit.id), orderedEquals(bytes));
    var fail = true;
    final controller = VisitController(store, (v) async {
      await store.mockUpload(v);
      if (fail) throw TimeoutException('lost acknowledgement');
    }, const Stream.empty())..offline.value = false;
    addTearDown(controller.onClose);
    await controller.sync();
    expect((await store.pending()).single.hasPhoto, isTrue);
    fail = false;
    await controller.sync();
    expect(await store.pending(), isEmpty);
    final row = (await store.db.query('mock_server')).single;
    expect(row['id'], visit.id);
    expect(row['photo'], orderedEquals(bytes));
  });

  test('reject oversized and unreadable photos before saving', () async {
    await expectLater(readPhoto(XFile.fromData(Uint8List(1500001))), throwsFormatException);
    await expectLater(readPhoto(XFile.fromData(Uint8List(5))), throwsA(anything));
  });

  test('lost acknowledgement retries with the same ID and no duplicate', () async {
    await store.save(visit);
    var attempts = 0;
    final controller = VisitController(store, (v) async {
      await store.mockUpload(v);
      if (++attempts == 1) throw TimeoutException('ack');
    }, const Stream.empty())..offline.value = false;
    addTearDown(controller.onClose);
    await controller.sync();
    expect(controller.failed.value, isTrue);
    expect((await store.pending()).single.id, visit.id);
    await controller.sync();
    expect(await store.pending(), isEmpty);
    expect(await store.db.query('mock_server'), hasLength(1));
    expect(controller.visits.single.synced, isTrue);
  });

  test('concurrent requests share a worker and pick up new saves', () async {
    final gate = Completer<void>();
    final started = Completer<void>();
    final sent = <String>[];
    final controller = VisitController(store, (v) async {
      sent.add(v.id);
      if (!started.isCompleted) started.complete();
      await gate.future;
    }, const Stream.empty())..offline.value = false;
    await store.save(visit);
    final work = controller.sync();
    await started.future;
    final next = Visit('Pharmacy', Outcome.followUp, '', DateTime.now());
    await controller.save(next);
    gate.complete();
    await work;
    expect(sent, [visit.id, next.id]);
  });

  for (final brightness in Brightness.values) {
    testWidgets('validate and discard on a small screen in $brightness', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(() {
        tester.view.reset();
        tester.platformDispatcher.clearAllTestValues();
      });
      Get.put(VisitController(store, store.mockUpload, const Stream.empty()));
      await tester.pumpWidget(const Fieldlog());
      await tester.tap(find.text('Log visit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save visit'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a shop name.'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Lake Market');
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      expect(tester.getBottomLeft(find.text('Save visit')).dy, lessThan(380));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.text('Today’s visits'), findsOneWidget);
      await Get.delete<VisitController>();
    });
  }
}
