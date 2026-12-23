//
//  ClearGlassSetting.swift
//  Bloom
//

import Foundation

enum ClearGlassSetting {
    static let supportsGlass: Bool = {
        guard #available(macOS 26, *) else { return false }
        #if DEBUG
            return !ProcessInfo.processInfo.arguments.contains("-UseBlur")
        #else
            return true
        #endif
    }()

    static let storageKey = "clearLiquidGlass"
}
