# Remini (front end)

Our senior project. A tablet app that shows someone with memory loss their own photos,
watches their face with the front camera, and learns which memories they react to best.

This repo is the **Flutter app**. The backend (FastAPI) gets its own repo.

All the face stuff happens on the tablet. No camera images get saved or sent anywhere,
only the result (like "positive, 82% sure").

## What's where

- `lib/`: the app's code, one folder per feature.
- `test/`: tests, same folders as `lib/`.
- `android/`, `ios/`: already set up (bundle ID, camera permission). You don't touch them.
- `assets/models/`: the emotion model goes here once it's trained.
- `docs/`: setup guide, how the app is organised, API contract, and why we decided things.

## Getting started

Install Flutter and Android Studio (steps in [docs/GETTING_STARTED.md](docs/GETTING_STARTED.md)), then:

```bash
git clone https://github.com/r-omar71/Remini-FE.git
cd Remini-FE
flutter pub get
flutter run
```

That's it. Android/iOS setup is already in the repo, so you don't configure anything.

No phone? Use the Android emulator. Steps are in [docs/GETTING_STARTED.md](docs/GETTING_STARTED.md).

## Where we're at

The repo's set up and **empty on purpose**: the app runs and shows a blank screen, in
English or Arabic. Everything else is yours to build.

**Start on the front end now. Don't wait for the camera.** I'm finishing face detection
separately and will plug it in later. Until then:

- Build the screens (caregiver screens, the session flow with the memory photos) without
  the camera.
- If a screen needs a reaction from the camera, use made-up data for now
  (e.g. `positive`, 0.8). The labels are in [docs/API_CONTRACT.md](docs/API_CONTRACT.md).
- Don't add a camera package or open the camera yourself. The face tracking module will
  give you that.

## Rules

- Don't push to `main`. Make a branch, open a PR, get one of us to approve.
- Never commit passwords, `.env` files, or photos of real people (us included).
- More in [CONTRIBUTING.md](CONTRIBUTING.md).

Trello: https://trello.com/b/6b0615cae8b137892753e7ee

Marwa · Shumokh · Remas · Reman · Ghaida. Supervised by Dr. Muna Altherwi.
