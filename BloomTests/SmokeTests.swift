//
//  SmokeTests.swift
//  Bloom
//

@testable import Bloom
import BloomCore
import Foundation
import Testing

@Suite("Smoke")
struct SmokeTests {
    @Test("Theme tokens load")
    func themeLoads() {
        #expect(Theme.spacing.md > 0)
        #expect(AppAccent.allCases.count == 8)
    }

    @Test("BloomCore links against the app")
    func coreLinks() {
        #expect(MnemonicPhrase.wordCount == 12)
    }
}
