import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import 'visits.dart';

class VisitController extends GetxController with WidgetsBindingObserver {
  VisitController(this.store, this.upload, this.connection);

  final VisitStore store;
  final Future<void> Function(Visit) upload;
  final Stream<bool> connection;
  final visits = <Visit>[].obs;
  final day = DateTime.now().obs;
  final offline = true.obs;
  final failed = false.obs;
  final readError = false.obs;
  final sending = ''.obs;
  final pendingCount = 0.obs;
  StreamSubscription<bool>? _subscription;
  Timer? _retry, _clock;
  int _attempt = 0;
  Future<void>? _active;
  bool _again = false;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _subscription = connection.distinct().listen((online) {
      offline.value = !online;
      if (online) unawaited(sync());
    }, onError: (Object _) => offline.value = true);
    _clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!DateUtilsLocal.same(day.value, DateTime.now())) unawaited(reload());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(sync());
  }

  Future<void> reload() async {
    try {
      final now = DateTime.now();
      visits.assignAll(await store.onDay(now));
      day.value = now;
      pendingCount.value = await store.pendingCount();
      readError.value = false;
    } catch (_) {
      readError.value = true;
    }
  }

  Future<void> save(Visit visit, {Uint8List? photo}) async {
    await store.save(visit, photo: photo);
    await reload();
    unawaited(sync());
  }

  // A save during an upload requests another pass without racing the first.
  Future<void> sync() {
    _again = true;
    return _active ??= _drain().whenComplete(() => _active = null);
  }

  Future<void> _drain() async {
    do {
      _again = false;
      _retry?.cancel();
      failed.value = false;
      try {
        if (!offline.value) {
          for (final visit in await store.pending()) {
            if (offline.value || isClosed) break;
            sending.value = visit.id;
            try {
              await upload(visit).timeout(const Duration(seconds: 10));
              await store.acknowledge(visit.id);
            } catch (_) {
              failed.value = true;
            } finally {
              sending.value = '';
            }
            await reload();
          }
        }
      } catch (_) {
        failed.value = true;
      }
      await reload();
      if (failed.value && !isClosed) {
        final seconds = min(60, 5 << min(4, _attempt++));
        _retry = Timer(Duration(seconds: seconds), sync);
      } else {
        _attempt = 0;
      }
    } while (_again && !isClosed);
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock?.cancel();
    _subscription?.cancel();
    _retry?.cancel();
    super.onClose();
  }
}

abstract final class DateUtilsLocal {
  static bool same(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}
