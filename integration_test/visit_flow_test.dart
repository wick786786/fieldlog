import 'dart:async';

import 'package:fieldlog/main.dart';
import 'package:fieldlog/visit_controller.dart';
import 'package:fieldlog/visits.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('log offline, reopen SQLite and reconnect', (tester) async {
    const path = 'integration.db';
    await deleteDatabase(path);
    final signal = StreamController<bool>.broadcast();
    var store = await VisitStore.open(databaseFactory, path);
    Future<void> start() async {
      final controller = VisitController(store, store.mockUpload, signal.stream);
      await controller.reload();
      Get.put(controller);
      await tester.pumpWidget(const Fieldlog());
      await tester.pumpAndSettle();
    }

    Future<void> pause() async {
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 1200));
    }

    await start();
    debugPrint('Visit log ready');
    await pause();
    await pause();
    await tester.tap(find.text('Log visit'));
    await pause();
    await tester.enterText(find.byType(TextField).first, 'Maple Street Market');
    await pause();
    await tester.tap(find.text('Follow up'));
    await pause();
    await tester.enterText(find.byType(TextField).last, 'Return Friday with the new price list.');
    await pause();
    await tester.tap(find.text('Save visit'));
    await pause();
    expect(find.text('Pending sync'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await Get.delete<VisitController>();
    await store.db.close();
    store = await VisitStore.open(databaseFactory, path);
    await start();
    expect(find.text('Maple Street Market'), findsOneWidget);
    await pause();
    signal.add(true);
    await pause();
    await pause();
    expect(find.text('Synced'), findsOneWidget);
    debugPrint('Upload verified');
    await pause();
    await signal.close();
    await Get.delete<VisitController>();
    await store.db.close();
  });
}
