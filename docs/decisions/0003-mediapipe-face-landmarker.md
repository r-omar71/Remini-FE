# 0003. Track faces with MediaPipe Face Landmarker

- **Status:** Accepted
- **Date:** 2026-11-30

## Context

The first version tracked faces with Google ML Kit face detection. On a phone it
worked, but the results weren't good enough for reading reactions:

- About 140 points (10 landmarks plus contours), and only three expression values
  (smile, left eye open, right eye open) that react to big movements only.
- With contours on, ML Kit turns tracking off, so every frame is detected from scratch.
  The box and points shake even when the head is still, and single frames lose the face.

The app reads reactions of people with cognitive impairment. Their reactions can be
small (a slight brow raise, pressed lips), so we need fine, steady measurements of
facial movement, not just "smiling or not". Testing and the jury demo run on an iPad
the team already owns (likely not a Pro, and nothing will be bought). Android stays
possible.

## Decision

Use **Google's MediaPipe Face Landmarker** through the official Flutter package
[`mediapipe_vision`](https://pub.dev/packages/mediapipe_vision) (publisher google.dev),
in live-stream mode, on the CPU.

Per face it gives 478 points (both irises included), **52 expression values**
("blendshapes" such as `browInnerUp`, `mouthPressLeft`, `eyeSquintRight`, each 0 to 1),
and the head's 3D pose. MediaPipe tracks the face from frame to frame and smooths it.

The engine sits behind the app's own `FaceTracker` interface and `FaceObservation` type,
so nothing outside `face_tracking/repository/` knows which engine runs. ML Kit stays for now
as a comparison on the debug screen and can be removed later.

## Options considered

- **MediaPipe Face Landmarker (chosen)**
  - Much richer and steadier output; blendshapes describe movement without
    interpreting it, which is the right input for our emotion model.
  - The same model runs in Python (`mediapipe` package), so `ml/` can extract exactly
    the same features from public datasets for training.
  - Same API on iOS and Android, and no native code of our own: the package's build
    hook bundles Google's library, and the model (3.6 MB) is bundled with the app.
  - Package is pre-1.0 (0.5.0); Google lists iPhone GPU as tested but not iPads, so
    we use the CPU.
- **Apple ARKit face tracking**: 1,220-point mesh and 52 blendshapes, very accurate
  with the depth camera of iPad Pros. Rejected: the depth advantage needs a Pro, it's
  iOS only, and its features can't be reproduced in Python for training.
- **ML Kit Face Mesh**: 468 points but Android only, beta, no expression values.
- **Keep ML Kit face detection**: its limit is the problem described above.

## Consequences

- `face_tracking/` is the reusable module: `MediaPipeFaceTracker` is the main
  implementation, `FaceSmoother` steadies any engine and holds the face through
  single missed frames.
- New setup step after changing the bundled models:
  `dart run mediapipe_core:bundle_models` (the model file is committed, so a fresh
  clone works as is).
- The emotion reader (FE-11) should read `FaceObservation.expressions` (blendshapes)
  and the head pose rather than raw pixels.
- CPU on purpose: results match MediaPipe in Python. GPU can be tried later with
  `MediaPipeFaceTracker(delegate: Delegate.gpu)`.
