# 0001. One repository for app, server, ML and docs

- **Status:** Superseded by [0004](0004-separate-frontend-backend-repos.md)
- **Date:** 2026-11-27

## Context

The project has a Flutter app, a FastAPI server, Python ML experiments and shared
documents (API contract, decisions). Five people work across these parts, and the app and
server must agree on the same names and payloads.

## Decision

Keep everything in one GitHub repository with top-level folders `app/`, `server/`,
`ml/` and `docs/`.

## Options considered

- **One repo (chosen):** one place to clone, one API contract file next to both sides,
  one PR can update the app, server and contract together, simpler for the report and
  for the supervisor to browse. Downside: CI must only check the parts that changed
  (handled with a path filter in `.github/workflows/ci.yml`).
- **Separate repos per part:** cleaner permissions and histories, but more overhead,
  contract drift between repos, and more links to keep track of. Pays off for larger
  teams than ours.

## Consequences

- Each folder has its own README and setup steps.
- CI runs only the app checks or only the server checks, depending on what changed.
- The exported `.tflite` model lives in `app/assets/models/`; training code and data
  stay in `ml/` (data is git-ignored).
