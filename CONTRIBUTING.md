# Contributing

How we work in this repo. Short on purpose. If something here is wrong or annoying,
change it in a pull request.

## 1. Branches

`main` is always working. Nobody pushes to it directly.

Make one branch per Trello card, named `type/card-id-short-description`:

| Type | Use for | Example |
| --- | --- | --- |
| `feat/` | new feature | `feat/fe-9-camera-stream` |
| `fix/` | bug fix | `fix/fe-10-mirrored-landmarks` |
| `chore/` | setup, configs, dependencies | `chore/ci-cache` |
| `docs/` | documentation only | `docs/api-contract-reactions` |
| `test/` | tests only | `test/fe-12-session-bloc` |
| `exp/` | experiments you may throw away | `exp/gpu-delegate` |

```bash
git switch main
git pull
git switch -c feat/fe-9-camera-stream
```

## 2. Commits

Small commits with a clear message. We use [Conventional Commits](https://www.conventionalcommits.org/):

```
feat(session): show one memory photo at a time
fix(face_tracking): keep the face when one frame is missed
docs: add reaction payload to the API contract
chore(deps): update go_router
```

The scope is the **feature folder** you changed (`patient_dashboard`, `session`, `face_tracking`,
...) or one of: `core`, `l10n`, `android`, `ios`, `deps`, `ci`. Leave it out if the
change is everywhere.

## 3. Pull requests

1. Push your branch and open a PR into `main`.
2. Fill in the PR template (what changed, which Trello card, how you tested).
3. CI must be green.
4. At least **one** teammate reviews and approves.
5. Use **Squash and merge**, then delete the branch.

Keep PRs small. One card = one PR is ideal. A PR that touches 40 files is hard to review.

### Reviewing a teammate's PR

- Pull it and run it if it changes behaviour.
- Ask questions, don't just approve.
- Be kind and specific: "This crashes if the list is empty, could we check for that?"

## 4. Before you push

```bash
dart format .
flutter analyze
flutter test
```

CI runs the same checks, so running them locally saves you a round trip.

## 5. Code style

- Feature-first folders, BLoC (bloc, event, state) for state. The full rules and how to add a screen are
  in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).
- Write names in English. Screen text goes in the translation files (`lib/l10n/`),
  never hard-coded, so Arabic works too.

## 6. Packages

Before adding a package to `pubspec.yaml`, check it on [pub.dev](https://pub.dev): a
verified publisher, recent updates, and support for Android **and** iOS. Say in the PR why
it's needed. If it's a big one (a new state, network or camera library), write a decision
record (section 8).

Dependabot opens one PR a month with package updates. Treat it like any PR: CI green,
then merge.

## 7. Secrets and privacy (important)

- Never commit `.env` files, keys, passwords, or tokens. Use `.env.example` to show
  which variables exist.
- Never commit photos or videos of real people, including teammates. Keep your own test
  media in `test_media/` (git-ignored) and use stock images in the repo.
- Camera frames are never saved or sent to the server. See
  [ADR 0002](docs/decisions/0002-on-device-emotion-analysis.md).

## 8. Decisions

When the team decides something that affects everyone (a library, a data format, a scope
change), add a short file in [`docs/decisions/`](docs/decisions/). Copy the template in
that folder. Two minutes now saves a long argument later, and it's ready-made material
for the report.

## 9. Definition of done

A card is done when:

- [ ] The "DONE WHEN" line on the Trello card is true
- [ ] Tests for the new logic exist and pass
- [ ] New screen text is in English **and** Arabic
- [ ] CI is green and the PR is merged
- [ ] Docs are updated if anything changed for others (API contract, setup steps)
