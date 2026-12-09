# 0006. Read reactions with a smile rule on MediaPipe's blendshapes

- **Status:** Proposed (Accepted when the PR that adds it merges)
- **Date:** 2026-12-10
- **Related:** [0002](0002-on-device-emotion-analysis.md) (on the tablet),
  [0003](0003-mediapipe-face-landmarker.md) (MediaPipe), [0005](0005-connect-app-to-backend.md)
  (the contract), Jira ARP-84

## Context

Sprint 1 has to save a reaction for each photo shown, but the emotion model isn't trained
yet. The contract allows `positive`, `neutral`, `negative` and `unknown`, with
`model_version` `smile-v1` and no `confidence_score`. The session already reduces the
labels read while a photo is on screen to one (the most frequent; on a tie the latest),
so the camera only has to give a label every few seconds. MediaPipe already gives each
face 52 blendshapes (0 to 1) and the head pose, on the tablet.

## Decision

A small, pure rule, `SmileRule` (`lib/features/session/models/smile_rule.dart`), run by
`FaceTrackingCameraService` on the largest face of every frame:

1. **Score:** the mean of `mouthSmileLeft` and `mouthSmileRight`.
2. **Smoothing:** a moving average with a 300 ms time constant, weighted by the time
   between frames, so 15 or 30 frames a second give the same result.
3. **Hysteresis:** the face counts as smiling once the smoothed score reaches **0.5**,
   and stops once it drops below **0.3**.
4. **Usable face:** a face was found, has both smile values, and the head is turned at
   most **35°** to the side and tipped at most **30°** up or down.
5. **One label every 2 s**, from the frames in that time (by their timestamps):
   `unknown` if the face was usable in half the frames or fewer; else `positive` if it
   was smiling in at least **half** the usable frames; else `neutral`. Never `negative`.

All numbers are in `SmileRuleConfig`. They are **starting values** (a clear smile is
usually above 0.5 in MediaPipe, a resting face below 0.2) and **must be tuned on the
iPad**: debug builds print each label and the smoothed score
(`Remini smile: positive (smoothed score 0.62)`).

`unknown` against `null`: a photo whose readings are mostly `unknown` is saved as
`unknown`, which the contract and the dashboard read as "no face found". `reaction: null`
stays for a photo with no readings at all (the camera was off or failed, or the photo
was on screen for less than one reading). Both are left out of `percent_positive`.

When the camera stops (pause, end, failure), the half-finished 2 s is dropped, as the
pretend camera does. Only the label leaves the camera service; frames are analysed in
memory and dropped (NFR-4).

## Options considered

- **Blendshape smile rule (chosen):** uses values MediaPipe already computes, no
  training, easy to explain to the jury and to tune. Only tells smiling from not
  smiling, so no `negative`.
- **Mean of both corners against the smaller one:** the smaller one would ignore a
  one-sided mouth movement, but older patients (after a stroke, for example) often smile
  more on one side. We chose the mean; the smaller one is a one-line change if tuning
  shows false smiles from talking.
- **Mouth-corner geometry from the 478 landmarks** (corners raised against the lip
  centre, mouth width against face width): no extra model, but needs our own
  normalisation for head pose, face size and each person's resting mouth; blendshapes
  already do that.
- **The `.tflite` emotion model** (FE-11): the target, with `negative` and a confidence
  score, but not trained yet. It replaces this rule behind the same `CameraService`,
  with a new `model_version`.

## Consequences

- Reactions are saved from the real camera; the summary and dashboard show positive,
  neutral and unknown.
- The thresholds, window and head limits are guesses until tested on the iPad with real
  faces and the demo room's light. A patient with a small or slow smile may read as
  `neutral`; the thresholds may need lowering for older faces.
- A 2 s reading can straddle two photos and goes to the photo on screen when it ends;
  with photos shown for about a minute each, that's a small error.
- The rule never produces `negative`, so `percent_positive` is positive against neutral
  only in Sprint 1.
