# Fieldlog

Fieldlog is a two-screen Flutter app for logging shop visits on iOS and Android. Save a shop name, an outcome and an optional note without a signal. Today shows the newest visits first, with the sync state of each one.

[Watch the iPhone simulator recording (MP4, 2.5 MB)](https://raw.githubusercontent.com/wick786786/fieldlog/main/docs/fieldlog.mp4) · [Design notes](MOBILE-DESIGN.md)

<p>
  <img src="docs/form.png" width="30%" alt="Entering a shop name with the keyboard open">
  <img src="docs/offline.png" width="30%" alt="A locally saved visit waiting for a connection">
  <img src="docs/synced.png" width="30%" alt="The same visit after reconnection">
</p>

## Run

Use Flutter stable with Dart 3.14.3 or later in the 3.x series. Tested with Flutter 3.50.3. Start an Android emulator or iOS simulator and run this from the project root.

```sh
flutter run
```

If multiple devices are available, select one when prompted or use `flutter run -d <device-id>`. No account, API keys or backend setup required.

## Try it offline

1. On Android, enable airplane mode and turn off Wi-Fi. Tap **Log visit**, enter the shop, choose an outcome and save.
2. Force-stop and reopen the app. The visit should still say **Pending sync**.
3. Reconnect. The label changes to **Syncing**, then **Synced**. Pull down on Today to trigger a manual pass.

To simulate a server accepting a visit and losing its first acknowledgement, run the following command and log a visit while online.

```sh
flutter run --dart-define=FAIL_FIRST_SYNC=true
```

The first upload in that process fails after writing to the stub. Wait five seconds for an automatic retry or tap **Retry now**. The stable visit ID prevents duplicate rows.

## How it works

- [VisitStore](lib/visits.dart) commits each visit to SQLite with a UUID and a pending flag in one insert. The form closes only after a successful local write. Today uses local midnight boundaries. Older visits stay on disk.
- [VisitController](lib/visit_controller.dart) uses GetX observables for the list and sync status. One worker drains pending visits across all days. It runs after saving, on launch, on resume, on reconnect and on manual refresh. Concurrent requests schedule another pass. Failed uploads retry after 5, 10, 20, 40 and then 60 seconds, capped at one minute.
- [Today](lib/today.dart) and [Log visit](lib/log_visit.dart) use Flutter navigation. GetX handles dependency injection and reactive state. Draft input stays with the form.
- **Synced means accepted by a local mock server table.** Connectivity is a signal from the OS. No visit leaves the phone and there is no cloud backup. A terminated app resumes work when reopened. Uninstalling clears local data.

## Checks

```sh
flutter analyze
flutter test
flutter test integration_test/visit_flow_test.dart -d <device-id>
```

The five host tests cover reopening SQLite, midnight boundaries, lost acknowledgements, overlapping saves and validation/discard in both themes. The recorded integration test injects a connection change and reopens a separate test database. It uses fictional shop data.

Also checked manually on a Pixel emulator in dark mode with airplane mode, force-stop, restart, reconnection and a failed first sync. The iPhone simulator and Pixel both kept Save visible above the keyboard.

## What I would change next

I would replace the stub with an authenticated API that accepts the visit UUID as an idempotency key. I would test interrupted requests against that API before adding background sync. Photos are outside this version.

Built with Codex. The launcher mark uses Google's Material Icons route glyph with a teal background. [Icon license](docs/MaterialIcons-LICENSE.txt).
