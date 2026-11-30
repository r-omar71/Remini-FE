# First-time setup (repo owner, once)

Only the person who owns the GitHub repo does this, **once**. Everyone else just clones
and follows the main [README](../README.md).

## Already done (no need to repeat)

These steps were done with Flutter 3.50.1 and are part of the repo:

- [x] `android/` and `ios/` generated with
      `flutter create --org sa.edu.uj.remini --project-name remini --platforms android,ios .`
      (bundle ID `sa.edu.uj.remini.remini`)
- [x] Camera permission added: `android.permission.CAMERA` in
      `android/app/src/main/AndroidManifest.xml`, and `NSCameraUsageDescription` in
      `ios/Runner/Info.plist` (without it iOS closes the app when the camera opens)
- [x] App name shown on the device: **Remini** (Android and iOS)
- [x] iOS signing team read from `ios/Flutter/Signing.xcconfig` (git-ignored, one per
      computer), so nobody's personal Apple team ID is in the shared project. Template:
      `ios/Flutter/Signing.xcconfig.example`
- [x] `flutter analyze` clean, `flutter test` passing, `dart format` clean

Because `android/` and `ios/` are committed, teammates never run `flutter create`.

## 1. Repo settings on GitHub

**Settings → Collaborators:** invite the teammates (and the supervisor if wanted).

**Settings → General → Pull Requests:**
- [x] Allow squash merging (untick merge commits and rebase merging)
- [x] Automatically delete head branches

**Settings → Rules → Rulesets → New branch ruleset** (target: `main`):
- [x] Restrict deletions
- [x] Block force pushes
- [x] Require a pull request before merging → required approvals: **1**
- [x] Require status checks to pass → add **CI passed**
  (it appears in the list after the first CI run; push once, then come back)

> Rulesets on **private** repos need GitHub Team or a free
> [GitHub Education](https://education.github.com/) upgrade. If the option is locked,
> apply for Education with your university email, or make the repo public.

**Settings → Code security:** turn on **Dependabot alerts** and **Dependabot security
updates**. Version updates are already configured in `.github/dependabot.yml`.

## 2. Tell the team

Send the repo link and ask everyone to:

1. Clone it: `git clone https://github.com/r-omar71/Remini-FE.git`
2. Read `README.md`, `CONTRIBUTING.md` and `docs/GETTING_STARTED.md`
3. Open the folder in VS Code and install the recommended extensions (VS Code will ask)
4. Run `flutter pub get` and `flutter run`
