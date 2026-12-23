//
//  BloomApp.swift
//  Bloom
//

import BloomCore
import OSLog
import SwiftUI

@main
struct BloomApp: App {
    @State private var appState = AppState()
    @State private var networkMonitor = NetworkMonitor()
    @State private var environment: AppEnvironment?
    @State private var startupError: String?

    init() {
        #if DEBUG
            if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil ||
                NSClassFromString("XCTestCase") != nil
            {
                return
            }
        #endif
        let result = Self.createEnvironment()
        _environment = State(initialValue: try? result.get())
        _startupError = State(initialValue: result.failureMessage)
    }

    private var windowTitle: LocalizedStringKey {
        #if DEBUG
            AppMode.current == .mock ? "Bloom · Demo" : "Bloom · Live server"
        #else
            "Bloom"
        #endif
    }

    var body: some Scene {
        Window(windowTitle, id: "bloom") {
            content
                .frame(minWidth: Theme.Mac.minWidth, minHeight: Theme.Mac.minHeight)
        }
        .defaultSize(width: Theme.Mac.width, height: Theme.Mac.height)

        Settings {
            if let environment {
                MacSettingsWindow()
                    .environment(environment.bloomManager)
                    .environment(appState)
                    .environment(networkMonitor)
            }
        }
    }

    private var content: some View {
        Group {
            if let environment {
                RootView()
                    .environment(appState)
                    .environment(networkMonitor)
                    .environment(environment.bloomManager)
            } else if let startupError {
                StartupFailureView(detail: startupError) {
                    let result = Self.createEnvironment()
                    environment = try? result.get()
                    self.startupError = result.failureMessage
                }
            }
        }
    }

    private static func createEnvironment() -> Result<AppEnvironment, Error> {
        do {
            return try .success(AppEnvironment.make())
        } catch {
            Logger.bloom.error("app failed to start: \(error, privacy: .private)")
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
