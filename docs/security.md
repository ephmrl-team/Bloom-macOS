# Security

Read this before touching the mnemonic, Keychain, logging, storage or anything that shows secret material.

## Secrets

- The mnemonic, derived keys, tokens, decrypted message bodies and the local database key never go into logs,
  analytics, crash text, `UserDefaults`, files or the general pasteboard.
- Keychain contracts match Bloom-iOS 1:1 and live in `BloomCore`:
  - Local store `KeychainHelper.shared`: service `pw.bloomapp.auth`, account `db_encryption_key`, accessible
    `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`, never `kSecAttrSynchronizable`.
  - iCloud store `ICloudKeychain`: service `pw.bloomapp.icloud`, account `recoveryKey`, accessible
    `kSecAttrAccessibleWhenUnlocked`, `kSecAttrSynchronizable = true`. It holds only the raw recovery key.
- Writes use `SecItemUpdate` first and `SecItemAdd` only on `errSecItemNotFound`; failures throw
  `KeychainError.status(_:)` and are logged with the status only, never the value.
- Do not rename an existing service or account without a migration plan — it silently logs every user out.
- The database key is deliberately kept on logout: deleting it while the encrypted database is still on disk
  leaves the next launch unable to open it. Logout clears SDK credentials through
  `BloomRootAPI.clearCredentials()` but deliberately keeps the iCloud recovery key.

## Local sign-in

The live Mac client stores the last successful login's raw recovery key with the shared device-only
Keychain helper under service `pw.bloomapp.auth`, account `mac_recovery_key`. The item is separate from the
database encryption key. Quick sign-in and phrase display request device authentication before reading it.
Only a missing local entry permits iCloud fallback. Logging out keeps this item. Deleting the account
removes it. Mock mode never touches it.

## macOS protections

- App Sandbox stays on (`com.apple.security.app-sandbox`) with the app's `keychain-access-groups` entitlement;
  iCloud Keychain sync is provided by the system E2EE keychain for `kSecAttrSynchronizable` items.
- Recovery phrase reveal is gated by `PhraseUnlock` via `LAContext` and `.deviceOwnerAuthentication` (Touch ID
  or the Mac password fallback; returns true when the device has neither). The app itself is not biometrically
  locked. Do not describe it as app-wide biometric protection, and do not add an "isUnlocked" flag as a
  substitute for `SecAccessControl` if an app-wide lock is added later.
- Secret screens must cover their content when the window is inactive or being captured; keep sensitive text
  out of window titles and notifications.
- Only user-selected files may be read or written outside the sandbox for avatars and chat exports.
- Files with user data use appropriate file protection; temporary exports are deleted after use or cancel.

## Logging

- Use `Logger.bloom` from `BloomCore` with explicit privacy:
  `Logger.bloom.error("keychain write failed: \(status, privacy: .public)")`. Interpolated user data is
  `.private`; secrets are never interpolated at all.
- No `print(`, no `NSLog(` anywhere — `Scripts/security-audit.sh` fails on both.

## Boundaries

- Everything that comes back from `BloomRoot` (chats, users, messages as JSON) is untrusted: decode with
  strict models, bound sizes, and log decode failures instead of `catch {}`.
- ATS stays on: no `NSAllowsArbitraryLoads`, no per-domain exceptions. No new permission, SDK, endpoint or
  entitlement without maintainer approval.
- Every change to secrets, storage, networking or input parsing needs tests in `BloomTests/` (or
  `BloomCoreTests` when it lives in `bloom-core`).
