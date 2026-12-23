import BloomCore
import OSLog

/// Keep the last successful login on this Mac, independently of iCloud availability.
struct MacSavedAccount {
    enum SignInResult {
        case signedIn
        case missing
        case failed
    }

    private static let service = "pw.bloomapp.auth"
    private static let account = "mac_recovery_key"

    static let current: Self? = AppMode.current.allowsRealAPI ? Self(
        readLocal: { try KeychainHelper.shared.readResult(service: service, account: account) },
        writeLocal: { try KeychainHelper.shared.save($0, service: service, account: account) },
        forget: { KeychainHelper.shared.delete(service: service, account: account) }
    ) : nil

    let readLocal: () throws -> String?
    let writeLocal: (String) throws -> Void
    let forget: () -> Void

    /// A denied read must not silently switch to a different account in iCloud.
    private func savedKey(using manager: BloomManager) throws -> (key: String, local: Bool)? {
        if let key = try readLocal() { return (key, true) }
        guard let key = manager.backend.savedRecoveryKey() else { return nil }
        return (key, false)
    }

    func remember(_ credential: String) throws {
        do {
            try writeLocal(MnemonicPhrase.rawKey(from: credential))
        } catch {
            // A previous account must not remain the default after a successful switch.
            forget()
            throw error
        }
    }

    func remember(_ credential: String, for manager: BloomManager) {
        do {
            try remember(credential)
            if manager.recoveryKeySaveFailed {
                manager.acknowledgeRecoveryKeySaveFailure()
            }
        } catch let KeychainError.status(status) {
            Logger.bloom.error("local recovery key save failed: \(status, privacy: .public)")
        } catch {
            Logger.bloom.error("could not store the local recovery key")
        }
    }

    /// The caller has already requested device-owner authentication.
    func signIn(using manager: BloomManager) async -> SignInResult {
        if manager.currentUser != nil { return .signedIn }
        do {
            guard let saved = try savedKey(using: manager) else { return .missing }
            guard !Task.isCancelled, await manager.loginUser(recoveryKey: saved.key) != nil else { return .failed }
            if !saved.local { remember(saved.key, for: manager) }
            return .signedIn
        } catch {
            return .failed
        }
    }

    func recoveryPhrase(using manager: BloomManager) -> String? {
        do {
            guard let saved = try savedKey(using: manager) else { return nil }
            return try MnemonicPhrase.phrase(fromRawKey: saved.key)
        } catch {
            return nil
        }
    }
}
