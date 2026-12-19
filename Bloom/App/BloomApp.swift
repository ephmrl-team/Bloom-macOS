//
//  BloomApp.swift
//  Bloom
//

import AppKit
import BloomCore
import OSLog
import SwiftUI

@main
struct BloomApp: App {
    @State private var environment: AppEnvironment?
    @State private var startupError: String?
    @AppStorage(AppAccent.storageKey) private var accentRaw = AppAccent.blue.rawValue

    init() {
        let result = Self.createEnvironment()
        _environment = State(initialValue: try? result.get())
        _startupError = State(initialValue: result.failureMessage)
    }

    var body: some Scene {
        WindowGroup {
            if let environment {
                RootView()
                    .environment(environment.bloomManager)
                    .accentColor(accent.color)
                    .tint(accent.color)
            } else {
                VStack(spacing: Theme.spacing.md) {
                    Text(startupError ?? "")
                    Button("Close") {
                        NSApplication.shared.terminate(nil)
                    }
                }
                .padding(Theme.spacing.xxl)
            }
        }

        Settings {
            SettingsPlaceholderView()
        }
    }

    private var accent: AppAccent {
        AppAccent(rawValue: accentRaw) ?? .blue
    }

    private static func createEnvironment() -> Result<AppEnvironment, Error> {
        do {
            return try .success(AppEnvironment.make())
        } catch {
            Logger.bloom.error("app failed to start: \(error, privacy: .public)")
            return .failure(error)
        }
    }
}

private extension Result {
    var failureMessage: String? {
        guard case let .failure(error) = self else { return nil }
        return error.localizedDescription
    }
}
