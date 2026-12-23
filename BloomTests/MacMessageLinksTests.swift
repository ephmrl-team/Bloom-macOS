@testable import Bloom
import Foundation
import Testing

@Suite("Mac message links")
struct MacMessageLinksTests {
    @Test("Plain messages need no link formatting")
    func plainText() {
        #expect(MacMessageLinks.text("Plain text") == nil)
    }

    @Test("A URL after emoji keeps its correct range")
    func linkRange() throws {
        let input = "🌿 Привет https://example.com/help"
        let message = try #require(MacMessageLinks.text(input))
        let linked = message.runs.filter { $0.link != nil }
        #expect(linked.count == 1)
        let run = try #require(linked.first)
        #expect(String(message[run.range].characters) == "https://example.com/help")
        #expect(run.link?.absoluteString == "https://example.com/help")
    }
}
