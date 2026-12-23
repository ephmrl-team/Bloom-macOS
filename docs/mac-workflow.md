# macOS workflow

How to build, launch and visually inspect Bloom on this Mac. No iOS Simulator and no Homebrew.

## Build and test

```bash
./Scripts/verify.sh
```

The script runs AGENTS.md length, file-size and security checks, SwiftFormat, SwiftLint, a universal Debug
build, a strict-concurrency build, a `lipo -info` slice check and `BloomTests` on `platform=macOS`.

Manual build:

```bash
xcodebuild -project Bloom.xcodeproj -scheme Bloom \
  -destination 'generic/platform=macOS' -configuration Debug \
  CODE_SIGNING_ALLOWED=NO build
```

## Launch in mock mode

```bash
APP=build/verify-derived-debug/Build/Products/Debug/Bloom.app
open -n "$APP" --args -AppMode=mock
# or directly, keeping the log in build/:
"$APP/Contents/MacOS/Bloom" -AppMode=mock > build/visual-app.log 2>&1 &
```

`-AppMode=mock` is resolved by `AppMode` in `BloomCore` and builds `BloomManager(backend: MockAPI())`.
Without the flag a Debug build talks to the real backend. The welcome screen appears by default. Add `-OpenMockChat`
to enter a sample conversation directly.

## Screenshot check

```bash
./Scripts/visual_check.sh
```

The script builds the app, launches it with `-AppMode=mock -OpenMockChat`, finds the Bloom window id via
`CGWindowListCopyWindowInfo`, captures it with `screencapture -l <windowID> build/screen.png`, then quits the
app. Inspect `build/screen.png` with native vision and fix clear defects; at most two iterations per change.

If the capture fails (no window server, permission denied), report that and list exactly what to check
manually on the Mac: window opens, sidebar shows chats or the empty state, selected conversation is visible,
titles use `Theme`, and the app quits cleanly.
