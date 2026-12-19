# Bloom macOS

Native macOS 15.0+ (universal `arm64` + `x86_64`) messenger skeleton. Shared logic, models, mocks and the
`BloomRoot.xcframework` binary live in the read-only sibling Swift package `../bloom-core` (`BloomCore`).

## Requirements

- Xcode 26+ (Swift 6.2 toolchain, Swift 5 language mode), macOS 15+.
- Sibling checkout of `bloom-core` at `../bloom-core`, with `Binaries/BloomRoot.xcframework` present (iOS
  device, iOS Simulator, macOS arm64+x86_64 slices; built from `bloom-root` via
  `gomobile bind -target=ios,iossimulator,macos ./client`).
- No Homebrew or iOS Simulator is used locally.

## Commands

```bash
./Scripts/verify.sh          # docs, sizes, security, format, lint, builds, tests
./Scripts/visual_check.sh    # build, launch with -AppMode=mock, capture build/screen.png
```

Manual launch in mock mode:

```bash
build/verify-derived-debug/Build/Products/Debug/Bloom.app/Contents/MacOS/Bloom -AppMode=mock
```

## Current state

- Minimal shell: `BloomApp`, `RootView` with a 2-column `NavigationSplitView` (chat list sidebar + chat
  detail placeholder), separate `Settings` window (⌘,), `Theme` tokens ported from Bloom-iOS (`NSColor`),
  `AppAccent`, `Assets.xcassets`, `Localizable.xcstrings` and `SmokeTests`.
- `BloomManager` comes from `BloomCore`; `-AppMode=mock` uses `MockAPI`.
- No feature screens yet. Progressive blur is not wired and will be added later as a separate package.
  Liquid Glass is reserved for macOS 26+ behind `#available(macOS 26, *)`.

See [AGENTS.md](AGENTS.md), [docs/reference.md](docs/reference.md) and [docs/mac-workflow.md](docs/mac-workflow.md).
