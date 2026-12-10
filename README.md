# Remini (front end)

## Where to start

Install Flutter and Android Studio (steps in [docs/GETTING_STARTED.md](docs/GETTING_STARTED.md)), then:

```bash
git clone https://github.com/r-omar71/Remini-FE.git
cd Remini-FE
flutter pub get
flutter run
```

That's it. Android/iOS setup is already in the repo, so you don't configure anything.

No phone? Use the Android emulator. Steps are in [docs/GETTING_STARTED.md](docs/GETTING_STARTED.md).

## What's where

- `lib/`: the app's code, one folder per feature.
- `test/`: tests, same folders as `lib/`.
- `android/`, `ios/`: already set up (bundle ID, camera permission). You don't touch them.
- `assets/models/`: the emotion model goes here once it's trained.
- `docs/`: setup guide, how the app is organised, API contract, and why we decided things.

## Where we're at

The repo's set up and **empty on purpose**: the app runs and shows a blank screen, in
English or Arabic. Everything else is yours to build.

**The camera is in.** Face tracking (MediaPipe) lives in `lib/features/face_tracking/`,
and screens reach it only through `CameraService`
(`lib/features/session/repository/camera_service.dart`):

- Don't open the camera yourself or use the `camera` package in a screen. Ask
  `CameraService` (see how the camera check and the session do it).
- Reactions are read by the smile rule (smiling = positive, face without a smile =
  neutral, no face = unknown; see [decision 0006](docs/decisions/0006-smile-rule.md)).
  Its thresholds still need tuning on the iPad.
- On an emulator, or to get made-up reactions, use the pretend camera:
  `flutter run --dart-define=FAKE_CAMERA=true`.

## Rules

- Don't push to `main`. Make a branch, open a PR, get one of us to approve.
- Never commit passwords, `.env` files, or photos of real people (us included).
- More in [CONTRIBUTING.md](CONTRIBUTING.md).

## Links

- Trello: _add the board link here_
- Jira: _add the board link here_

Marwa · Shumokh · Remas · Reman · Ghaida. Supervised by Dr. Muna Altherwi.
