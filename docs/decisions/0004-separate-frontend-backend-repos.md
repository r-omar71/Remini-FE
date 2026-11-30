# 0004. Separate repositories for the app and the backend

- **Status:** Accepted
- **Date:** 2026-11-30
- **Supersedes:** [0001](0001-monorepo.md)

## Context

[0001](0001-monorepo.md) put the app, server, ML work and docs in one repository. Since
then the team has split into front-end and back-end work, each with its own tools
(Flutter vs Python), checks and release pace. Most pull requests touch only one side,
and Sprint 1 doesn't use the backend at all.

## Decision

Use one repository per part:

- **Remini-FE** (this repo): the Flutter app, with the Flutter project at the root.
- **Backend repo**: the FastAPI server, created when backend work starts.

The emotion model training (`ml/`) isn't in either yet. Its only output for the app is the
exported `.tflite` file, which is committed into `assets/models/` here.

## Options considered

- **Separate repos (chosen):** each repo has its own focused README, CI, issues and
  permissions; front-end teammates never need Python installed and vice versa; CI is
  simpler (no path filters). Downside: the API contract has to be kept in step across
  two repos.
- **Keep the monorepo:** one place for everything and one PR can change both sides, but
  every teammate clones and sees everything, and CI needs path filtering to stay fast.

## Consequences

- The API contract is the bridge between the repos. It lives in
  [`docs/API_CONTRACT.md`](../API_CONTRACT.md) until the backend repo exists; then the
  backend owns it and this repo links to it. Endpoint changes are agreed before they are
  built, on both sides.
- Decisions that affect both sides are written in the repo where the work happens and
  linked from the other.
- The app finds the backend through `API_URL` (`lib/core/config/app_config.dart`), so the
  two are deployed and run independently.
