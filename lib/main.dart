import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import 'theme.dart';
import 'today.dart';
import 'visit_controller.dart';
import 'visits.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final store = await VisitStore.open(databaseFactory, 'fieldlog.db');
    var failOnce = const bool.fromEnvironment('FAIL_FIRST_SYNC');
    final controller = VisitController(store, (visit) async {
      await store.mockUpload(visit);
      if (failOnce) {
        failOnce = false;
        throw StateError('Simulated lost acknowledgement');
      }
    }, network());
    await controller.reload();
    Get.put(controller);
    runApp(const Fieldlog());
  } catch (_) {
    runApp(Fieldlog(retry: main));
  }
}

Stream<bool> network() async* {
  final monitor = Connectivity();
  yield !(await monitor.checkConnectivity()).contains(ConnectivityResult.none);
  yield* monitor.onConnectivityChanged.map((event) => !event.contains(ConnectivityResult.none));
}

class Fieldlog extends StatelessWidget {
  const Fieldlog({super.key, this.retry});
  final VoidCallback? retry;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Fieldlog',
    theme: fieldTheme(Brightness.light),
    darkTheme: fieldTheme(Brightness.dark),
    home: retry == null
        ? const Today()
        : Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not open the visit log.'),
                  TextButton(onPressed: retry, child: const Text('Try again')),
                ],
              ),
            ),
          ),
  );
}
