# Fieldlog

A two-screen Flutter app for recording shop visits with intermittent signal. Log a shop name, choose an outcome, and optionally add a note. Today's list uses the phone's local calendar day, newest first.

## Run

With Flutter stable (developed on 3.47.5) and an Android device or emulator running, use this command from the repository root.

```sh
flutter run
```

Flutter resolves the packages on first run. If multiple devices are connected, use `flutter run -d <device-id>`. The iOS target requires a Mac with Xcode. No API keys or backend setup are needed.

## Try it offline

1. Turn off Wi-Fi and mobile data. Check that the status changes to **Offline**.
2. Tap **Log visit**, enter a shop and outcome, and tap **Save visit**. The visit appears as **Pending**.
3. Force-close the app and reopen it while still offline. The visit and note should still be there.
4. Reconnect. The visit changes to **Synced** automatically.
5. To test a server error while online, open the status menu and enable **Simulate sync failure**. Save another visit. Disable the simulation to trigger an immediate retry. The simulation resets on restart.

## How it works

- [VisitLog and LocalStore](lib/visits.dart) use one SQLite row as both the visit and its queued work. Save waits for the insert to finish. If it fails, the form stays open with the input intact.
- The local stub writes a copy into a separate SQLite table keyed by visit ID. **Synced** means the stub accepted the visit. No data leaves the phone. Replaying a request after a crash overwrites the same receipt.
- One worker sends pending rows oldest first. It stops on failure and retries after 5, 10, 20, 40, then 60 seconds, capped at one minute. Reconnection, resume, a new save or manual retry can trigger an earlier attempt. Pending work survives termination and resumes on launch.
- [Today's screen](lib/main.dart) shows only today's visits. The pending count covers every day. The [form](lib/form.dart) requires an explicit outcome so an accidental default cannot record an order.

## Checks

```sh
flutter test
flutter analyze
```

The [tests](test/widget_test.dart) use an in-memory store and Flutter's test clock to check restart and retry timing, concurrent saves, form validation and the day filter.

## What I'd change next

I'd replace the stub with an authenticated API and use a client-generated UUID for each visit so different phones can safely retry against the same server. I'd also query today's rows and the pending queue separately instead of loading the entire history as the dataset grows.

Built with Flutter and Codex.
