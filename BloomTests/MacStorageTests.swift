@testable import Bloom
import BloomCore
import Foundation
import Testing

@Suite("Mac storage boundaries")
struct MacStorageTests {
    @Test("Cache controls cannot clear the chat database")
    func preservesDatabase() {
        #expect(!LocalCacheCategory.chats.canClear)
    }

    @Test("Only Bloom subdirectories can be selected for cleanup")
    func scopesUserDirectories() throws {
        let standard = StorageLocations.standard()
        let app = StorageLocations.bloomApp
        let identifier = try #require(Bundle.main.bundleIdentifier)
        #expect(app.chats == standard.chats)
        #expect(app.documents != standard.documents)
        #expect(app.documents?.deletingLastPathComponent() == standard.media?.deletingLastPathComponent())
        #expect(app.cache == standard.cache?.appending(component: "BloomExports"))
        #expect(app.caches == standard.caches?.appending(component: identifier))
        #expect(app.httpStorages == standard.httpStorages?.appending(component: identifier))
        #expect(app.splashBoard == nil)
    }
}
