#!/usr/bin/env bash
# Builds and launches Bloom in mock mode, then captures the Bloom window to build/screen.png.
set -uo pipefail
cd "$(dirname "$0")/.."
export PATH="/usr/local/bin:/opt/homebrew/bin:$PATH"

mkdir -p build
derived="build/verify-derived-debug"
log="build/visual-build.log"

echo "== Build (Debug) =="
if ! xcodebuild -project Bloom.xcodeproj -scheme Bloom \
    -destination 'generic/platform=macOS' \
    -derivedDataPath "$derived" \
    -configuration Debug CODE_SIGNING_ALLOWED=NO COMPILER_INDEX_STORE_ENABLE=NO \
    ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO build > "$log" 2>&1; then
    echo "BUILD FAILED, see $log"
    grep -E "error:" "$log" | sort -u | head -20
    exit 1
fi

app="$derived/Build/Products/Debug/Bloom.app"
binary="$app/Contents/MacOS/Bloom"
if [ ! -x "$binary" ]; then
    echo "Binary not found: $binary"
    exit 1
fi

echo "== Launch (mock) =="
"$binary" -AppMode=mock -OpenMockChat > build/visual-app.log 2>&1 &
app_pid=$!
cleanup() {
    kill "$app_pid" 2>/dev/null || true
    wait "$app_pid" 2>/dev/null || true
}
trap cleanup EXIT

cat > build/window_id.swift <<'SWIFT'
import CoreGraphics
import Foundation

let pid = CommandLine.arguments.dropFirst().first.flatMap(Int.init)
let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
let windows = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] ?? []
for window in windows where (window[kCGWindowOwnerPID as String] as? Int) == pid {
    if let layer = window[kCGWindowLayer as String] as? Int, layer == 0,
       let number = window[kCGWindowNumber as String] as? Int,
       let bounds = window[kCGWindowBounds as String] as? [String: Any],
       let width = bounds["Width"] as? Double, width > 100
    {
        print(number)
        exit(0)
    }
}
exit(1)
SWIFT

window_id=""
for _ in $(seq 1 40); do
    window_id=$(swift build/window_id.swift "$app_pid" 2>/dev/null || true)
    [ -n "$window_id" ] && break
    sleep 0.25
done

if [ -z "$window_id" ]; then
    echo "Could not find a Bloom window (is a window server available?)"
    exit 1
fi

echo "== Capture window $window_id =="
if ! screencapture -x -l "$window_id" build/screen.png; then
    echo "screencapture failed"
    exit 1
fi
echo "Saved build/screen.png"
