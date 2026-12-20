# Fieldlog

Fieldlog is a two-screen Flutter app for logging shop visits on iOS and Android. Save a shop name, an outcome, an optional note and a shop front photo without a signal. Today shows the newest visits first, with the sync state of each one.

[Watch the Android offline photo demo (MP4)](https://raw.githubusercontent.com/wick786786/fieldlog/main/docs/fieldlog.mp4) · [Design notes](MOBILE-DESIGN.md)

<p>
  <img src="docs/today.png" width="23%" alt="Empty day in airplane mode">
  <img src="docs/form.png" width="23%" alt="A shop visit with a photo attached">
  <img src="docs/offline.png" width="23%" alt="A locally saved visit waiting for a connection">
  <img src="docs/synced.png" width="23%" alt="The same visit after reconnection">
</p>

The fictional Maple Street Market image was generated for this gallery demo. No example data is bundled with the app.

## Run

Use Flutter stable with Dart 3.14.3 or later in the 3.x series. Tested with Flutter 3.50.3. Start an Android emulator or iOS simulator and run this from the project root.

```sh
flutter run
```

If multiple devices are available, select one when prompted or use `flutter run -d <device-id>`. No account, API keys or backend setup required.

## Try it offline

1. On Android, enable airplane mode and turn off Wi-Fi. Tap **Log visit**, enter the shop, choose an outcome and tap **Take photo**. Confirm the picture, then tap **Save visit**. The **Gallery** option also works with images stored locally.
2. Force-stop and reopen the app. The visit should still say **Pending sync**. Tap the photo to view it full-screen and pinch to zoom.
3. Reconnect. The label changes to **Syncing**, then **Synced**. Pull down on Today to trigger a manual pass.

To simulate a server accepting a visit and losing its first acknowledgement, run the following command and log a visit while online.

```sh
flutter run --dart-define=FAIL_FIRST_SYNC=true
```

The first upload in that process fails after writing to the stub. Wait five seconds for an automatic retry or tap **Retry now**. The stable visit ID prevents duplicate rows.

## Photos

The native picker requests a maximum of 1280 pixels per side and quality 80. The app checks that the result decodes and is at most 1.5 MB before attaching it. Retake or remove an image before saving. On an iOS simulator, use Gallery because the simulator has no physical camera.

SQLite schema v2 adds a nullable photo column to both tables. Existing visits keep their IDs and sync state. A single insert saves the photo bytes with the visit. The list queries metadata and loads images as they become visible. The sync worker copies each image with its visit before marking the row synced. Unsaved drafts exist only in memory.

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

Eight host tests cover the v1 migration, photo validation, reopening SQLite, midnight boundaries, lost acknowledgements, byte-for-byte photo retry, overlapping saves and form validation in both themes. Two iOS simulator integration tests exercise photo preview with native SQLite and the visit form with a simulated reconnection.

On a Pixel emulator I also captured a photo with the virtual rear camera in airplane mode, force-stopped and reopened the app, then reconnected with the first acknowledgement set to fail. The local photo matched the single mock-server copy byte for byte. I checked the gallery separately. Physical camera hardware was not tested.

## What I would change next

I would replace the stub with an authenticated API that accepts the visit UUID as an idempotency key. I would test interrupted requests against that API before adding background sync. For a larger field deployment I would keep thumbnails in the list and upload full photos separately with resumable transfers.

Built with Codex. The launcher mark uses Google's Material Icons route glyph with a teal background. [Icon license](docs/MaterialIcons-LICENSE.txt).
