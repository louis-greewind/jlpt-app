# NihongoDojo — Handoff (2026-12-11)

SwiftUI iOS app to learn Japanese / pass JLPT. Path: `/run/media/green-wind/PROJECT/IosAPP/jlpt-app`.

## Repo state
- Git (real `git`). Branches: `master`, `dev-n4-n1` (current). Tags: `v0.1.0-n5`, `v0.2.0-data`.
- Uncommitted: one-line change in `datagen/vc.py` (the old dulwich wrapper `~/tools/jlpt_vc.py` is obsolete).
- Phase 1 (N5 complete) is written but has NEVER been compiled.
- Level switcher (N5–N1) is wired (`Content.level`, `RootView` rebuilds on change). N4 has lessons, grammar Qs and 5 mock exams (`datagen/build_n4.py`). N3–N1 have vocab/kanji/sentences only (no lessons/exams yet).
- No git remote is configured and `gh` is not installed: the user wants the repo pushed to their GitHub repo — ask for the URL, then `git remote add origin <url>` and push branches + tags.
- Commit identity: `git -c user.name=Claude -c user.email=noreply@anthropic.com` (no global identity set).
- Data generator scripts: `datagen/`; raw datasets: `~/jlpt-data/`.

## Toolchain state
- Swift 6.4.3 via swiftly; xtool at `~/tools/xtool/xtool`.
- apt packages installed. `swift build` on Linux fails only with `no such module 'SwiftUI'` (expected).
- Xcode xip downloaded: `~/Downloads/Xcode_27.2.xip` (2.05 GB).
- NOT done: `xtool setup` (no Darwin SDK, no Apple ID auth yet). The user must run it in their own terminal (needs their Apple ID; never enter credentials for them). Keep the SDK/xip out of the git repo.

## Next steps
1. User runs `~/tools/xtool/xtool setup`.
2. `xtool dev build`; fix compile errors in `NihongoDojo/`.
3. `swift test` for logic tests in `Tests/NihongoDojoTests`.
4. Add level switcher (N5–N1) using existing `n4..n1_*.json`.
5. Write N4 grammar lessons, listening/reading items, and 5 original N4 mock exams (as done for N5; official past papers are copyrighted — write original ones).
6. Commit on branches, tag every validation point (user wants to validate versions later). Keep status updates short.

## Sidebar
Sessions were filed under a sidebar section named "IosAPP".
