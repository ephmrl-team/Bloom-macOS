# Bloom macOS

Bloom is a native messenger for macOS 15 and later. The universal app runs on Apple Silicon and Intel.
The Mac target uses SwiftUI, AppKit and the shared BloomCore package.

## Build and run

Use Xcode 26 or later. Check out [bloom-core](https://github.com/ephmrl-team/bloom-core) in the sibling
directory `../bloom-core`. Swift Package Manager downloads the pinned BloomRoot binary through BloomCore.
Open `Bloom.xcodeproj`, select **Bloom** and **My Mac**, and use the team's signing configuration for a live run.

A normal launch connects to the live service. Messages sent there reach real users. To try the app with
sample data, add these arguments to the Run action in the Debug scheme.

| Launch arguments | Result |
| --- | --- |
| `-AppMode=mock` | Start at the welcome screen with a test account |
| `-AppMode=mock -OpenMockChat` | Open the first sample conversation |
| `-AppMode=mock -OpenMockChat -UseBlur` | Preview the material fallback on macOS 26 |

## Using Bloom

- A valid session reopens automatically. **Continue on this Mac** requests device authentication and
  uses the locally saved account, falling back to iCloud Keychain when the local entry is absent.
  **Continue with Mnemonic** accepts the 12 recovery words in numbered order. Keep a separate backup.
- Search the sidebar with Command-F, start a conversation with Command-N and open Settings with Command-comma.
  Press Return to send and Shift-Return for a new line. Right-click a conversation or message for actions.
- **Copy in Bloom** keeps the message in the current app session. Chat export writes JSON or plain text
  to a file selected in the save panel. The profile editor uses the system picker for avatars.
- Liquid Glass is available on macOS 26 and later. Earlier releases use system materials.
  Push notifications and camera capture are outside this Mac client.

## Checks

```bash
./Scripts/verify.sh
./Scripts/visual_check.sh
```

The verification script runs static checks, universal and strict-concurrency builds, and BloomTests.
The visual check starts a separate temporary mock process, captures only its window in `build/screen.png`
and stops that process. Use a signed build to check live credentials and synchronization.

## Packages

BloomCore owns account, storage and messaging logic. The Mac app uses the following UI and image packages
already used by [Bloom-iOS](https://github.com/ephmrl-team/Bloom-iOS).

| Package | Version range | License | Data used |
| --- | --- | --- | --- |
| [Lottie](https://github.com/airbnb/lottie-ios) | 4.5.0 to below 5.0 | Apache-2.0 | Bundled Face ID animation |
| [Blobs](https://github.com/ephmrl-team/Blobs) | 0.1.0 to below 0.2 | MIT | Avatar placeholder shape and colors |
| [libwebp](https://github.com/SDWebImage/libwebp-Xcode) | 1.6.0 to below 2.0 | BSD-3-Clause | Selected avatar pixels for WebP encoding |

See [project rules](AGENTS.md), [reference notes](docs/reference.md), [security](docs/security.md)
and [Mac workflow](docs/mac-workflow.md).
