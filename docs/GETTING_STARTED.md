# Getting started (read this first)

Welcome to the Remini front-end repo. This page explains what's here, why it's set up
this way, and what you need to do to start working. About 10 minutes to read.

## Where we are (last update: 2026-11-30)

- We split the project into **separate repos**: this one for the Flutter app, and one for
  the backend that will be created when backend work starts
  ([decision 0004](decisions/0004-separate-frontend-backend-repos.md)).
- This repo is set up and **empty on purpose**: the app runs and shows a blank start
  screen in English or Arabic. It has automatic checks on every pull request, and team
  rules for branches and reviews.
- **Start building the front end now; don't wait for the camera.** Face detection
  (MediaPipe, 478 face points, 52 expression values) is being finished on the iPad
  separately, and Shumokh will plug it in later as `lib/features/face_tracking/`.
  Until then, build screens without the camera, use made-up reactions (e.g. `positive`,
  0.8) where a screen needs one, and don't add a camera package yourself.

## Do I only need to clone it?

**Almost.** Clone it, install the tools (once per computer), and run one install
command. You do **not** need to create the project, generate Android/iOS folders or
configure anything: that was done once and is already in the repo, so everyone gets the
same setup.

```bash
git clone https://github.com/r-omar71/Remini-FE.git
cd Remini-FE
flutter pub get
flutter run
```

### Installing the tools (macOS)

1. **Flutter:** follow <https://docs.flutter.dev/get-started/install/macos>.
   Check with `flutter --version` (3.47 or newer).
2. **Android Studio:** <https://developer.android.com/studio>. Open it once and finish the
   setup wizard (accept the licenses). Then in **More Actions → SDK Manager → SDK
   Tools**, tick **Android SDK Command-line Tools** and apply.
3. Run `flutter doctor`. **Flutter** and **Android toolchain** must be ✓. A ✗ on Xcode is
   fine unless you test on an iPhone or iPad.

Windows works too: same steps, using the Windows Flutter install page.

### Testing without a phone

The camera features only work on Android or iOS, not in a browser, so you use the
**Android emulator** (a virtual phone in a window on your laptop):

1. Android Studio → **More Actions → Virtual Device Manager → +** → pick a phone →
   download the recommended system image → Finish.
2. To use your laptop webcam as the phone's front camera: edit the device (pencil
   icon) → *Additional settings* → **Camera → Front: Webcam0**.
3. Press ▶ to start it, then `flutter run`.

The first `flutter run` takes 5–10 minutes (it downloads Android build tools). After
that it's seconds. While it runs, press `r` in the terminal after saving a file to
**hot reload** (like Live Server for web), and `q` to quit.

### Testing on a real device

- **Android:** *Settings → About → tap Build number 7 times*, then *Developer options →
  USB debugging*, plug in, and accept the prompt on the device.
- **iPhone / iPad:** needs a Mac with Xcode, plus a one-time signing step per computer:
  copy `ios/Flutter/Signing.xcconfig.example` to `ios/Flutter/Signing.xcconfig` and put
  your Apple team ID in it (the file explains where to find it). That copy is
  git-ignored, so it stays on your computer and never gets committed. Don't pick a team in
  Xcode's *Signing & Capabilities* tab instead: that writes your ID into the shared
  project file.

Use profile mode for real speed: `flutter run --profile`. Debug mode is much slower.

### Run against the real back end

A plain `flutter run` uses **made-up data**, so you don't need the back end to work on
screens. To use the real one:

1. Start the back end on your laptop as its
   [README](https://github.com/mukhaverse/Remini-BE) and
   [docs/DEMO.md](https://github.com/mukhaverse/Remini-BE/blob/main/docs/DEMO.md) explain (database,
   seed, then `uvicorn app.main:app --host 0.0.0.0 --port 8000`).
2. Run the app with its address:

   ```bash
   flutter run --dart-define=API_URL=http://<ip>:8000
   ```

   | Where the app runs | `<ip>` |
   | --- | --- |
   | Android emulator | `10.0.2.2` (the emulator's name for your laptop) |
   | iOS simulator | `127.0.0.1` |
   | Real tablet | your laptop's Wi-Fi IP (`python -m scripts.network_info` in the back end prints it); both on the same Wi-Fi |

   Add `--dart-define=TEST_PATIENT_ID=<id>` with the seeded patient's id if it differs
   from the app's default (DEMO.md has the exact line).

In debug builds the console prints which one the app uses (`Remini: using the backend
at ...` or `Remini: using made-up data`). On an iPad, accept the *local network*
prompt the first time. If a screen shows a connection error, open
`http://<ip>:8000/health` in the device's browser first: it should show
`{"status":"ok"}`.

## What's in the repo and why

```
Remini-FE/
├── lib/            the app's code
├── test/           tests, same folders as lib/
├── android/ ios/   native projects, already configured
├── assets/models/  the exported emotion model (.tflite) goes here
├── docs/           architecture, API contract, decisions, this guide
└── .github/        automatic checks (CI), PR template, Dependabot
```

**Face analysis runs on the tablet, not the server**
([decision 0002](decisions/0002-on-device-emotion-analysis.md)): patients' faces never
leave the device and are never saved. This is the safest option under PDPL, works without
internet and has no delay. The server only ever gets the result: label, confidence,
time, model version.

### Inside the app

```
lib/
├── app/            start-up, app widget, routes (list of screens), language switch
├── core/           shared theme, settings, layout sizes, orientation lock
├── l10n/           English + Arabic text (all screen text goes here)
└── features/       one folder per feature
    └── patient_dashboard/  caregiver's patient dashboard (bloc/, models/, repository/, view/, widgets/)
```

Each feature keeps its own logic (`bloc/`: bloc, event, state), data (`models/`,
`repository/`), screens (`view/`) and pieces (`widgets/`).
New features go in a new folder (for example `features/session/`). Full detail and the
steps for adding a screen: [ARCHITECTURE.md](ARCHITECTURE.md).

### Where the backend fits

```
Tablet app (this repo)                        Backend (Remini-BE)
camera → face tracking → emotion reader → label ──▶ patient, photos, saved sessions
        (all on the device)                         (accounts from Sprint 2)
```

The app talks to the backend through the endpoints in the
[API contract](API_CONTRACT.md), which the backend repo owns. Without `API_URL` the app
uses made-up data shaped exactly like the contract, so you can work without the backend
running.

### What's already there for you

- **Automatic checks (CI):** every pull request runs formatting, lint and tests. A PR
  can't be merged until they pass.
- **Tests** that check a screen in English and Arabic, so you can copy the pattern.
- **English + Arabic** with right-to-left layout, and large touch targets for older
  users.
- **VS Code setup:** open the `Remini-FE` folder in VS Code and accept the recommended
  extensions. Run configurations are in the Run panel.

## How we work (short version)

Full rules: [CONTRIBUTING.md](../CONTRIBUTING.md).

1. Take a Trello card and move it to **In Progress**.
2. `git switch main && git pull`, then make a branch: `feat/fe-9-camera-stream`.
3. Commit small steps, push, open a pull request. Fill in the template.
4. CI must pass and one teammate approves. **Squash and merge**, move the card to Done.

Never push straight to `main`, and never commit `.env` files, passwords, or photos or
videos of real people (including us).

## Stuck?

Run `flutter doctor` and `flutter pub get` first, then ask in the group with the full
error text.
