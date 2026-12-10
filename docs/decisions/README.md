# Decision records

Short notes about decisions that affect the whole team. One file per decision,
numbered in order. These double as material for the report (Chapter 4/5 justifications).

| # | Decision | Status |
| --- | --- | --- |
| [0001](0001-monorepo.md) | One repository for app, server, ML and docs | Superseded by 0004 |
| [0002](0002-on-device-emotion-analysis.md) | Face and emotion analysis runs on the tablet | Accepted |
| [0003](0003-mediapipe-face-landmarker.md) | Track faces with MediaPipe Face Landmarker | Accepted |
| [0004](0004-separate-frontend-backend-repos.md) | Separate repositories for the app and the backend | Accepted |
| [0005](0005-connect-app-to-backend.md) | Connect the app to the back end through the contract | Proposed |
| [0006](0006-smile-rule.md) | Read reactions with a smile rule on MediaPipe's blendshapes | Proposed |

## Adding one

1. Copy [`template.md`](template.md) to `NNNN-short-title.md` (next number).
2. Fill it in: half a page is plenty.
3. Add it to the table above in the same PR.

Status is one of: **Proposed** (still discussing), **Accepted**, **Superseded by NNNN**.
Don't delete old decisions; mark them superseded, so the history stays.
