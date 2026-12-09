# 0002. Face and emotion analysis runs on the tablet

- **Status:** Accepted
- **Date:** 2026-11-27

## Context

During a session, the front camera watches the patient's face while each memory photo is
shown. The patient's facial response has to be turned into a reaction (label +
confidence) for that photo. This can happen in two places:

1. **On the server:** the app sends camera frames to an API endpoint; Python runs the
   model and returns the label.
2. **On the device:** the app runs face detection and the emotion model itself; only the
   result is sent to the server.

The faces belong to people with cognitive impairment, which is highly sensitive
health-related data under the Saudi PDPL.

## Decision

Run face detection and emotion analysis **inside the app on the tablet**. Camera frames
stay in memory, are never saved and never sent. The server only receives
`label`, `confidence`, `timestamp`, `model_version` (see [API contract](../API_CONTRACT.md)).

> **Note (2026-12-08):** the agreed contract names these `emotion_type`, `confidence_score`,
> `recorded_at` and `model_version`, one reaction per photo shown (see
> [0005](0005-connect-app-to-backend.md)). The decision itself is unchanged.

## Options considered

- **On the device (chosen)**
  - Faces never leave the tablet: nothing to intercept, nothing stored on a server,
    much less to justify under PDPL.
  - Works without internet; instant response; no GPU server to pay for.
  - Harder parts: converting camera images into the model's input in Dart, and
    converting the trained model from PyTorch to `.tflite`. Face detection itself is a
    ready-made plugin (Google ML Kit).
- **On the server**
  - Easier for the ML work (everything stays in Python, any model can be used).
  - But: several images per second over the network, delay, server cost, and patients'
    faces travel over the internet and reach a server, which brings the biggest privacy
    burden.

## Consequences

- At session time the ML lives in the app (`lib/features/face_tracking/` and,
  later, the emotion reader). It's a module inside the app, not screen work.
- Model training is offline only: train or fine-tune, then export `.tflite` into `assets/models/`.
- The `EmotionReader` interface keeps this swappable: a server-based reader could be
  added later without rewriting the session.
- Labels and confidence values are still health-related data, so the server still needs
  HTTPS, authentication and per-patient access rules.
