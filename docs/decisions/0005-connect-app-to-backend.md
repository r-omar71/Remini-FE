# 0005. Connect the app to the back end through the contract

- **Status:** Proposed (Accepted when the PR that adds it merges)
- **Date:** 2026-12-08
- **Related:** [0004](0004-separate-frontend-backend-repos.md) (separate repos)

## Context

By the end of Sprint 1 the back end (Remini-BE) has all six endpoints built and tested against
its [API contract](https://github.com/mukhaverse/Remini-BE/blob/main/docs/API_CONTRACT.md), and
the app has every Sprint 1 screen, but it still reads made-up data from `MockPatientApi`.

Before connecting the two, a review found that the app and the contract didn't agree, even
though both sides' tests passed:

- `session-photos` and `sessions` arrive wrapped in an object (`{patient_id, memories}`,
  `{patient_id, sessions}`); the app expected bare lists.
- In `GET /sessions/{id}`, each photo has one `reaction` object (or `null`); the app read
  per-photo counts.
- The app sent `shown_memories` with a list of `reactions`; the server takes
  `session_memories` with one `reaction` (or `null`) and refuses unknown fields, so every save
  would have failed with 422.
- The app re-sorted photos and put the ones without `manual_order` first; the server puts them
  last.
- The dashboard called `GET /me`, which doesn't exist until accounts arrive (Sprint 2).
- The app's test patient ID wasn't the seeded one.

The cause was the same each time: the mock made up its own shapes, and the app's tests only
talked to the mock, so nothing compared the app with the real contract.

## Decision

1. **One contract, owned by the back end.** `Remini-BE/docs/API_CONTRACT.md` is the only copy.
   This repo's `docs/API_CONTRACT.md` becomes a link to it, as 0004 planned. When the app and
   the contract disagree, the app changes, unless both teams agree to change the contract
   first (contract version and change log updated in the same PR).
2. **The mock follows the contract exactly,** and the app's tests check it. The JSON
   examples from the contract are copied into the app's test fixtures, and tests check that
   the app reads every example and that the `POST /sessions` body has exactly the contract's
   fields. The mock's `saveSession` refuses a wrong body the way the server does.
3. **One reaction per photo is worked out on the tablet.** The app keeps every reading while a
   photo is shown, then sends one: the label read most often (on a tie, the most recent),
   timed at its last reading. No readings means `reaction: null`. The summary after a session
   uses the same rule, so it shows what the server will show.
4. **The server's order is final.** The app shows photos and sessions in the order they
   arrive and doesn't sort them again.
5. **No made-up endpoints.** The app doesn't call `GET /me` in Sprint 1; the dashboard works
   without the caregiver's name. It comes back with accounts in Sprint 2.
6. **Real or mock is chosen at build time.** `flutter run --dart-define=API_URL=http://<ip>:8000`
   uses the real back end (`HttpPatientApi`, on the `http` package). Without `API_URL`, the
   app uses the mock, so anyone can run it without the back end.
7. **Plain `http://` only outside release builds.** Android allows cleartext in the debug and
   profile builds only. iOS allows local-network connections (`NSAllowsLocalNetworking`)
   without switching App Transport Security off. Release builds need HTTPS, which comes with
   hosting (after Sprint 1).

## Options considered

- **Change the back end to fit the app:** fewer app changes, but the back end's shapes are
  documented, tested (156 tests) and match the database names. The app's shapes were never
  agreed. Rejected.
- **Keep two contract copies in step by hand:** this is how they drifted. Rejected.
- **Generate the app's models from the server's OpenAPI (`/openapi.json`):** removes drift
  for good, but adds code generation and a build step the team doesn't know yet, late in
  Sprint 1. Worth looking at again when the API grows (see the contract to-do).
- **A placeholder `GET /me` on the server:** the dashboard would keep its greeting, but it adds
  an endpoint that would be thrown away or changed with real accounts. Rejected.
- **`dio` instead of `http`:** interceptors would help with tokens later, but it's a bigger
  dependency. `http` is the Dart team's package and `MockClient` tests it easily. All calls go
  through one small client class, so swapping later touches one file.

## Consequences

- A contract change now needs a back-end PR (contract, models and tests) and an app PR
  (fixtures, models and mock). The fixture tests fail until both are done, which is the point.
- Mock data and real data look the same (same patient, photo IDs and descriptions), so
  screenshots and demos match.
- The face-tracking work must hand the session one reaction per photo through the existing
  rule, not a new shape.
- To-do list for keeping the two repos' docs in step:
  [Remini-BE `docs/CONTRACT_TODO.md`](https://github.com/mukhaverse/Remini-BE/blob/main/docs/CONTRACT_TODO.md).
