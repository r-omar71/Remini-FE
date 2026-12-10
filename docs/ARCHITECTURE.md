# Architecture

This is a living overview of the app. It describes where the project is heading, and it
gets updated when a decision changes it.

## The big picture

```
┌──────────────────────── Tablet (Flutter app, this repo) ──────────────┐
│                                                                       │
│  Front camera ──▶ Face tracking  ──▶ Emotion reader ──▶ Reaction      │
│   (frames stay      (MediaPipe,         (smile rule now,   label +    │
│    in memory)        on device)          real model later) confidence │
│                                                                       │
│  Session screen shows photo N  ◀──────── reaction is linked to it     │
└───────────────────────────────────────────────┬───────────────────────┘
                                                │ HTTPS, results only
                                                ▼
                      ┌──────────── Backend (FastAPI, separate repo) ───┐
                      │  accounts · patients · memories · sessions ·   │
                      │  reactions · (Sprint 2+) scoring and ordering  │
                      └───────────────┬──────────────────┬──────────────┘
                                      ▼                  ▼
                                 PostgreSQL       Private photo storage
```

**Offline, outside the app:** the emotion model is trained in Python, converted to a
`.tflite` file, and that file is copied into `assets/models/`. Python never runs during a
session.

## Why the analysis runs on the tablet

See [ADR 0002](decisions/0002-on-device-emotion-analysis.md). In short: patients' faces
never leave the device, nothing needs to be uploaded or stored, it works without
internet, and it responds instantly.

## Folders

Feature-first. Each feature owns its own data, logic and screens:

```
lib/
├── main.dart                 entry point
├── app/                      bootstrap (start-up), MaterialApp, router, language switch
├── core/                     shared by all features: theme, config, layout breakpoints,
│                             orientation lock, API error shape, small shared widgets
├── l10n/                     app_en.arb, app_ar.arb (+ generated/, git-ignored)
└── features/
    ├── patient_dashboard/    caregiver's patient dashboard (start screen for now)
    │   ├── bloc/             PatientDashboardBloc, …Event, …State
    │   ├── models/           Patient, SessionSummary, ReactionLabel, TrendRange
    │   ├── repository/       PatientRepository, PatientApi (swap point), Http/MockPatientApi
    │   ├── view/             PatientDashboardPage, AllSessionsPage, SessionDetailsPage
    │   └── widgets/          header, start card, trend chart, recent sessions
    └── session/              run-session screen (placeholder, locked to landscape)
test/                         mirrors lib/; helpers/ has shared test tools
assets/models/                exported .tflite models
```

Planned features, as they arrive:

```
features/
├── face_tracking/    camera + MediaPipe pipeline, no screens, reusable (ADR 0003)
├── emotion_reader/   turns face readings into a reaction (card FE-11)
├── session/          shows memory photos and records reactions
└── auth/, patients/, memories/   caregiver screens, once the backend exists
```

A feature folder uses only the layers it needs:

```
features/<name>/
├── bloc/       <name>_bloc.dart, <name>_event.dart, <name>_state.dart
├── models/     plain models and pure functions, no Flutter, no plugins (unit tested)
├── repository/ talks to the outside world: camera, plugins, the API, storage
├── view/       the page(s), one route each
└── widgets/    pieces used by the pages
```

## Rules of thumb

- **Dependencies point inwards.** `view` → `bloc` → `repository` → `models`. `models`
  imports nothing from the other layers.
- **Features don't import each other's internals.** If two features need the same thing,
  it moves to `core/`, or one feature exposes a small public class (like `FaceTracker`)
  that the other uses. A new feature (for example `session/`) **reuses**
  `face_tracking/` instead of opening the camera again.
- **State in blocs, not widgets.** Widgets read state with `BlocBuilder` /
  `context.select` and add events to the bloc. Screens only display state.
- **Depend on interfaces for hardware and network.** A bloc takes an abstract class
  (`FaceTracker`, later `SessionRepository`) in its constructor, so tests pass in a fake
  with no camera and no server.
- **Imports:** always `package:remini/...`. Material comes from
  `package:material_ui/material_ui.dart` (it moved out of the Flutter SDK in 3.47;
  `package:flutter/material.dart` is deprecated).
- **No hard-coded text.** Add strings to `lib/l10n/app_en.arb` *and* `app_ar.arb`, then
  use `AppLocalizations.of(context).yourKey`. Prefix keys with the feature
  (`sessionNextPhoto`).
- **Layout that works in Arabic:** use `start`/`end` (e.g. `EdgeInsetsDirectional`,
  `PositionedDirectional`) instead of `left`/`right`.
- **Large touch targets:** buttons are at least 56 high (`AppTheme.minTouchTarget`). The
  users are older adults.

## Adding a screen

1. Create `lib/features/<name>/` with `view/<name>_page.dart` (with a `routePath`) and,
   if it has state, a bloc (bloc, event and state files).
2. Add a `GoRoute` in `lib/app/router.dart`.
3. Add strings to both `.arb` files.
4. Add tests under `test/features/<name>/` (bloc tests with `bloc_test`, page tests with
   `tester.pumpApp` from `test/helpers/`).

## Real backend or mock data

`PatientApi` has two versions, picked in `lib/app/bootstrap.dart` at build time:

- **`HttpPatientApi`** (`--dart-define=API_URL=...` given): calls the backend through
  `core/network/api_client.dart`, the only file that imports `package:http`. It sends and
  reads JSON as UTF-8, waits at most `AppConfig.requestTimeout`, and turns every failure
  into an `ApiException` (the backend's error code, `network_error` when the server can't
  be reached, `unknown_error` otherwise).
- **`MockPatientApi`** (no `API_URL`): returns made-up JSON shaped like the backend
  (snake_case, UUID ids, UTC ISO dates, durations in seconds, a count per reaction label,
  errors as `{"error": {"code", "message"}}`), so the app runs without the backend.

Both return the decoded JSON body, and the repositories parse it with the same code.

## Screen orientation

Every screen turns freely (portrait and landscape). Only the run-session screen is locked
to landscape: its route wraps the page in `LandscapeOnly`
(`core/orientation/screen_orientation.dart`).

## Settings

Build-time settings are passed with `--dart-define` and read in
`lib/core/config/app_config.dart`:

```bash
flutter run --dart-define=API_URL=http://192.168.1.20:8000
flutter run --dart-define=FAKE_CAMERA=true   # pretend camera, e.g. on an emulator
```

Without `API_URL` the app uses made-up data (`AppConfig.useRealBackend` is false).
Plain `http://` is allowed only for the demo setup: Android debug and profile builds
(`usesCleartextTraffic` in `android/app/src/debug` and `src/profile`) and, on iOS, local
network addresses (`NSAllowsLocalNetworking`). Release builds need HTTPS.

## Privacy rules (summary)

- Camera frames: in memory only, never saved, never sent.
- The backend receives: label, confidence, timestamp, model version.
- Memory photos: private storage, short-lived links.
- Development and Sprint 1 use test accounts and stock photos only, no real patient data.

## Camera and face tracking

`face_tracking/` (copied from the face tracking prototype) opens the camera and runs
MediaPipe Face Landmarker. Screens never use it directly: they talk to `CameraService`
(`features/session/repository/camera_service.dart`), which has two versions:

- `FaceTrackingCameraService`: the real one. Wraps `FaceTracker`, works out "face in the
  oval" with `FaceFraming` (the same oval the screen draws, `FaceGuide.ovalIn`),
  supplies the live preview, and reads reactions with the smile rule.
- `FakeCameraService`: pretend camera for tests and emulators (`FAKE_CAMERA=true`).

Reactions come from the **smile rule** (`session/models/smile_rule.dart`, ARP-84,
[ADR 0006](decisions/0006-smile-rule.md)): every 2 s it labels the frames in between as
`positive` (smiling), `neutral` (face, no smile) or `unknown` (no usable face), from
MediaPipe's `mouthSmileLeft` / `mouthSmileRight` and the head pose, and saves them as
`smile-v1`. The session saves the most frequent label per photo. Its thresholds are in
`SmileRuleConfig` and still need tuning on the iPad. The emotion model will replace it
behind the same `reactions` stream; no screen or bloc changes.
