# Bloom macOS — reference notes

Optional detail behind [`AGENTS.md`](../AGENTS.md). Nothing here overrides the invariants there.

## Toolchain facts

- Xcode 26+, deployment target macOS 15.0, Swift 5.0 language mode.
- Build settings: `SWIFT_APPROACHABLE_CONCURRENCY = YES`, `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`,
  `SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY = YES`, `ENABLE_USER_SCRIPT_SANDBOXING = YES`,
  `ENABLE_HARDENED_RUNTIME = YES`, App Sandbox on (`Bloom/Bloom.entitlements`).
- Universal binary: `ARCHS = "arm64 x86_64"`, `ONLY_ACTIVE_ARCH = NO` for Debug and Release.
- Dependencies: local package `../bloom-core` (`BloomCore`, which bundles `BloomRoot.xcframework`, `Bip39` and
  `swift-collections`). `BloomCore` is read-only from this repo; change it in `bloom-core` with its own tests.
- Assets and strings are copied from Bloom-iOS: `Bloom/Assets.xcassets` and `Bloom/Localizable.xcstrings` (en + ru).

## Commands

```bash
# Universal Debug build
xcodebuild -project Bloom.xcodeproj -scheme Bloom \
  -destination 'generic/platform=macOS' -configuration Debug \
  ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO build

# Strict concurrency
xcodebuild -project Bloom.xcodeproj -scheme Bloom \
  -destination 'generic/platform=macOS' SWIFT_STRICT_CONCURRENCY=complete \
  CODE_SIGNING_ALLOWED=NO build

# Unit tests on this Mac
xcodebuild -project Bloom.xcodeproj -scheme Bloom \
  -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO test

# Verify everything
./Scripts/verify.sh
```

Check the universal slices:

```bash
lipo -info build/verify-derived-debug/Build/Products/Debug/Bloom.app/Contents/MacOS/Bloom
```

## Liquid Glass and availability

- Keep the deployment target at macOS 15.0. Gate every macOS 26 API behind `#available(macOS 26, *)`.
- On macOS 15 fall back to `Theme` surfaces and standard materials; never hand-roll a blur while progressive
  blur is not yet wired (it will arrive as a separate package).
- Use `Theme` tokens for colors, spacing, radii, borders and toolbar title metrics.

## Performance budgets

| Metric | Budget |
|---|---|
| Frame time on ProMotion displays (60–120 Hz) | ≤ 8.3 ms, never > 16.6 ms in steady state |
| Hitch time ratio during scroll/transitions | < 5 ms/s |
| Cold launch to first interactive frame | record a baseline, no regression > 10 % |
| Main-thread hang | none ≥ 250 ms |
| Memory during a 60 s scripted chat scroll | no unbounded growth, no leaks |

SwiftUI specifics: no sorting, filtering or formatting in `body`; stable `Identifiable` ids in `ForEach`;
`LazyVStack`/`List` for long collections; no `AnyView`; pass values instead of whole stores; animate
compositor-only properties (opacity, offset, scale) rather than layout sizes; use `Canvas`/`drawingGroup` for
heavy drawing; decode and downsample images off the main thread.

## AppKit policy

Default to SwiftUI. Use AppKit (in Swift, via `NSViewRepresentable`) when SwiftUI cannot meet the budget or
lacks the API (text input, window/menu control, `NSSavePanel`, `screencapture`-driven visual checks). Use
Objective-C only for a measured CPU-bound hot loop, in `Bloom/Native/`, with class prefix `BLM`, ARC,
`NS_ASSUME_NONNULL_BEGIN`, lightweight generics, no per-call allocation and `os_log` with `%{private}`.

A replacement is accepted only with a before/after measurement on real hardware, a Release build, an
improvement of ≥ 15 % on the target metric (or ≥ 1 ms per frame at p95), and a committed performance test.

## Testing notes

- Unit tests are deterministic and fast (< 100 ms), with no network, no production Keychain service name and
  no real clock or randomness — inject small protocols.
- Shared logic tests live in `bloom-core`; this repo tests UI/AppKit-specific pieces in `BloomTests/`.
- `SmokeTests` checks the app target links `Theme`, `AppAccent` and `BloomCore`.

## Commit messages

Single-line subject, English, imperative mood, capitalized first word (`Add`, `Fix`, `Show`, `Split`,
`Remove`…), ≤ 72 characters, no trailing period, no Conventional Commits prefixes, no ticket numbers. Use the
body (blank line, wrapped at 72 columns, bullets with `-`) only for the reason behind a non-obvious change,
verification commands, before/after numbers, or what was not verified.

## Dependencies and history

- Prefer the platform SDK. A new package needs maintainer approval, a version range, a GPLv3-compatible
  license and a note about the data it can access.
- Do not commit `DerivedData/`, `build/`, `*.xcuserstate`, `xcuserdata/`, `*.xcresult` or signing material.
  Commit `Package.resolved` when it changes.
- `README.md` is the user-facing setup and limitations reference; update it when behavior changes.
