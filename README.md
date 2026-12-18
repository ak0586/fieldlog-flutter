# Fieldlog

A two-screen Flutter app for recording shop visits with intermittent signal. Log a shop name, choose an outcome, and optionally add a note and a shop front photo. Today's list uses the phone's local calendar day, newest first.

[Watch the Android demo](docs/fieldlog-demo.mp4) · Save a visit during a simulated outage and see it sync after recovery.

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

## Shop photos

Select **Camera** or **Gallery** on the form. Tap the preview to zoom or use the bin to remove it before saving. Photos are resized to fit 1280 × 1280. The app rejects results larger than 1 MB to keep SQLite reads small on Android. A saved photo remains available after restart, even offline.

## Directory structure

```text
lib/                # Flutter application code
├── main.dart       # Launches Fieldlog
├── app_theme.dart  # Defines shared colors and button styles
├── controllers/    # Coordinates local saves, sync and automatic retries
├── data/           # Stores visits and photos in SQLite and runs the sync stub
├── models/         # Defines visit details and possible outcomes
├── screens/        # Handles startup, today's visit list and the log form
├── services/       # Picks and resizes photos from the camera or gallery
└── widgets/        # Reusable visit cards, outcome controls and photo previews
docs/               # Android screen recording linked at the top of this README
```

## How it works

- [VisitLog](lib/controllers/visit_log.dart) and [LocalStore](lib/data/visit_store.dart) use one SQLite row as both the visit and its queued work. The photo is saved in the same insert. Schema version 2 adds nullable photo columns to existing databases. Save waits for the insert to finish. If it fails, the form stays open with the input intact.
- The local stub writes a copy into a separate SQLite table keyed by visit ID. **Synced** means the stub accepted the visit. No data leaves the phone. Replaying a request after a crash overwrites the same receipt.
- One worker sends pending rows oldest first. It stops on failure and retries after 5, 10, 20, 40, then 60 seconds, capped at one minute. Reconnection, resume, a new save or manual retry can trigger an earlier attempt. Pending work survives termination and resumes on launch.
- [Today's screen](lib/screens/today_screen.dart) shows only today's visits. The pending count covers every day. The [form](lib/screens/visit_form.dart) requires an explicit outcome so an accidental default cannot record an order.

## Checks

```sh
flutter test
flutter analyze
```

The [tests](test/widget_test.dart) use an in-memory store and Flutter's test clock to check restart and retry timing, concurrent saves, form validation, the day filter and photo selection, removal and saving.

On an Android emulator, I installed the upgrade over the previous build, checked that the original visit remained, captured a photo with the virtual camera, saved it and verified that the photo reopened after a cold start. The iOS target has not been tested.

## What I'd change next

I'd replace the stub with an authenticated API and use a client-generated UUID for each visit so different phones can safely retry against the same server. I'd also query today's rows and the pending queue separately instead of loading the entire history as the dataset grows.

Built with Flutter.
