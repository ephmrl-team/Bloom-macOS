#if DEBUG
    @testable import Bloom
    import BloomCore
    import Foundation
    import Testing

    @Suite("Continue on this Mac")
    @MainActor
    struct MacSavedAccountTests {
        private struct Denied: Error {}

        private func samplePhrase() throws -> String {
            let input = String(repeating: "00", count: 16)
            return try MnemonicPhrase.phrase(fromRawKey: input)
        }

        @Test("The next launch can sign in without a synced key or a second phrase entry")
        func localLogin() async throws {
            var stored: String?
            let account = MacSavedAccount(readLocal: { stored }, writeLocal: { stored = $0 }, forget: { stored = nil })
            let phrase = try samplePhrase()
            try account.remember(phrase)
            #expect(stored != nil && stored != phrase)
            let manager = BloomManager(backend: MockAPI())
            let result = await account.signIn(using: manager)
            #expect(result == .signedIn)
            #expect(manager.currentUser != nil)
            #expect(account.recoveryPhrase(using: manager) == phrase)
            account.forget()
            #expect(stored == nil)
        }

        @Test("A local account wins over an unrelated synchronized account")
        func localFirst() async throws {
            let backend = MockAPI()
            _ = try await backend.login(recoveryKey: "different")
            let local = try MnemonicPhrase.rawKey(from: samplePhrase())
            let account = MacSavedAccount(readLocal: { local }, writeLocal: { _ in Issue.record() }, forget: {})
            let result = await account.signIn(using: BloomManager(backend: backend))
            #expect(result == .signedIn)
            #expect(backend.savedRecoveryKey() == local)
        }

        @Test("Sign in from a synced key once and save it on this Mac")
        func migrateSyncedLogin() async throws {
            let backend = MockAPI()
            _ = try await backend.login(recoveryKey: samplePhrase())
            var stored: String?
            let account = MacSavedAccount(readLocal: { nil }, writeLocal: { stored = $0 }, forget: {})
            let result = await account.signIn(using: BloomManager(backend: backend))
            #expect(result == .signedIn)
            #expect(stored != nil)
        }

        @Test("A denied read cannot sign in to a different account")
        func deniedRead() async throws {
            let backend = MockAPI()
            _ = try await backend.login(recoveryKey: samplePhrase())
            let account = MacSavedAccount(
                readLocal: { throw Denied() },
                writeLocal: { _ in Issue.record() },
                forget: {}
            )
            let manager = BloomManager(backend: backend)
            let result = await account.signIn(using: manager)
            #expect(result == .failed)
            #expect(manager.currentUser == nil)
            #expect(account.recoveryPhrase(using: manager) == nil)
        }

        @Test("A failed write after switching accounts removes the outdated key")
        func failedWrite() throws {
            var cleared = false
            let account = MacSavedAccount(readLocal: { nil }, writeLocal: { _ in throw Denied() }, forget: {
                cleared = true
            })
            let phrase = try samplePhrase()
            #expect(throws: Denied.self) { try account.remember(phrase) }
            #expect(cleared)
        }

        @Test("Missing keys do not register an account")
        func missingKey() async {
            let manager = BloomManager(backend: MockAPI())
            let account = MacSavedAccount(readLocal: { nil }, writeLocal: { _ in Issue.record() }, forget: {})
            let result = await account.signIn(using: manager)
            #expect(result == .missing)
            #expect(manager.currentUser == nil)
        }

        @Test("A session that already exists needs no key lookup")
        func activeSession() async {
            let manager = BloomManager(backend: MockAPI())
            manager.currentUser = MockData.me
            let account = MacSavedAccount(
                readLocal: { throw Denied() },
                writeLocal: { _ in Issue.record() },
                forget: {}
            )
            let result = await account.signIn(using: manager)
            #expect(result == .signedIn)
        }
    }
#endif
