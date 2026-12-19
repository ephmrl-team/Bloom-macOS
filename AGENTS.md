# AGENTS.md — Bloom macOS

Rules for agents working here — hard rules unless marked "prefer". Deeper notes live in `docs/` (`docs/reference.md`):

## Where to look first

`docs/reference.md` (toolchain, builds, CI) · `docs/navigation.md` (macOS UX) · `docs/animations.md` (motion)
`docs/security.md` (Keychain, logging) · `docs/mac-workflow.md` (build, mock launch, screenshots)

## Project

- macOS 15.0+ native messenger, SwiftUI + AppKit where needed. Bundle `pw.ephmrl.bloom`, target `Bloom`, scheme `Bloom`.
- Universal binary: `arm64` + `x86_64` (`ARCHS = "arm64 x86_64"`, `ONLY_ACTIVE_ARCH = NO`).
- `../bloom-core` (`BloomCore`) is a read-only local dependency: import `BloomCore`; never edit it from this
  repo and never import `BloomRoot` directly. It bundles the shared logic, models, mocks and `BloomRoot.xcframework`.
- Swift 5.0 with `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, `SWIFT_APPROACHABLE_CONCURRENCY = YES` and
  `SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY = YES`: everything is main-actor unless marked otherwise.
  Move parsing, crypto, audio and I/O off it with `nonisolated`, an `actor` or `@concurrent`.
- State: `@Observable` injected with `.environment(...)`. Never add `ObservableObject`, `@Published` or Combine.
- Navigation: 2-column `NavigationSplitView`; Settings is a separate window (⌘,). Enter sends, Shift+Enter
  inserts a newline, right click uses native `.contextMenu`. No iOS TabView/KeyboardTracker/Dynamic Island.
- Progressive blur is not wired yet (separate package later); Liquid Glass is gated with `#available(macOS 26, *)`.
- Sources sit in a file-system-synchronized group: new files under `Bloom/` are picked up automatically.
  Never edit `project.pbxproj` to add Swift files — only for build settings, targets or packages.
- macOS scripts live in `Scripts/` only, never in `Bloom/`; artefacts go to `build/`. No Homebrew on this
  legacy Intel Mac: use installed tools or official upstream tarballs unpacked outside the repository.

## Code style

- One primary type per file, named after the file. Features in `Features/<Feature>/`, shared UI in
  `Components/`, extensions in `Extensions/<Type>+<Purpose>.swift`, models in `Core/` or `../bloom-core`.
- Limits: file ≤ 250 lines (soft 150), type ≤ 200, function ≤ 40 (soft 25), `body` ≤ 50 (soft 30),
  parameters ≤ 6 (soft 4), nesting ≤ 4. Extract a subview or helper instead of growing a file.
- 4-space indent, ≤ 120 columns, no trailing whitespace. `private` by default, `let` over `var`,
  early `guard` exits, no commented-out code except deliberately parked feature stubs.
- No `print(`, no `NSLog(`: use `os.Logger` (`Logger.bloom` from `BloomCore`). No `!`, `try!`, `as!`,
  `fatalError` outside tests and previews.
- Use catalog icons from `Bloom/Assets.xcassets` as `Image("<name>").renderingMode(.template)`; never draw or
  generate one. Ask before adding a new icon.
- Colors, spacing, radii, borders and toolbar title metrics come from `Theme` (`Bloom/Core/Theme.swift`).
  No literal colors or magic spacing in views — add a token when one is missing. Buttons: 44×44, icon 28×28.
- Only the chat list title is 18 pt bold rounded with a leading 23 pt catalog icon and a 6 pt gap
  (`Theme.chatListTitle`). Every other toolbar title is 17 pt semibold rounded (`Theme.toolbarTitle`).
- User-facing strings go into `Bloom/Localizable.xcstrings` (en + ru). No hardcoded literals in new code.

## Security

- Never log, print or paste secrets; only the recovery key may sync via the dedicated iCloud Keychain store.
- Keychain writes use `ThisDeviceOnly` locally; the iCloud recovery key uses `WhenUnlocked` and
  `kSecAttrSynchronizable`, with typed errors instead of swallowing them.
- Local service `pw.bloomapp.auth` / account `db_encryption_key`; iCloud `pw.bloomapp.icloud` / `recoveryKey`.
- App Sandbox stays on. ATS stays on. No new permissions, SDKs, endpoints or entitlements without asking first.
- Do not weaken Keychain or biometric handling, and do not claim protections the code does not implement.

## Scope and tests

- Touch only the files the task needs. No drive-by refactors, renames or reformatting.
- Add tests only when asked or for a bug fix (with a regression test); Swift Testing lives in `BloomTests/`.
- Never change bundle ID, deployment target, signing, Swift version or actor-isolation defaults unless asked.

## Git

- **Run `git commit` or `git push` only when the maintainer explicitly asks in the current task.** Never
  `git push --force`, rewrite history or discard work you did not create.

## Autonomous pipeline — run it yourself on every task

1. Read the `docs/*.md` above, then the target files. Edit only what the task needs.
2. Run `./Scripts/verify.sh` (AGENTS.md length, file sizes, security audit, swiftformat, `swiftlint --strict`,
   macOS Debug build, strict-concurrency build, universal slice check, `BloomTests` on macOS) until exit 0.
3. Changed UI, layout or animation → `./Scripts/visual_check.sh`, inspect `build/screen.png` with native
   vision and fix clear defects. Two iterations at most.
4. Report changed files, each command result, what was not verified and whether `README.md` changed.

**No iOS Simulator locally, ever.** macOS builds use `-destination 'generic/platform=macOS'` or `'platform=macOS'`.
