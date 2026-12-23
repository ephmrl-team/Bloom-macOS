//
//  Router.swift
//  Bloom
//
//  Created by Аскольд on 10.08.2026.
//

import SwiftUI

@Observable
final class Router {
    var path = NavigationPath()
    var presentedSheet: ModalRoute?
    var selectedChatID: Int?
    private(set) var resolvedChatID: Int?
    var copiedMessage: String?

    func resolveConversation(_ id: Int) {
        resolvedChatID = id
    }

    func showConversation(_ id: Int?) {
        path = NavigationPath()
        selectedChatID = id
        resolvedChatID = id
    }

    private var pendingRoute: Route?

    func push(_ route: Route) {
        path.append(route)
    }

    func pop() {
        if !path.isEmpty {
            path.removeLast()
        }
    }

    func presentModal(_ route: ModalRoute) {
        presentedSheet = route
    }

    func dismissModal() {
        presentedSheet = nil
    }

    func selectChat(id: Int) {
        pendingRoute = .chat(id: id)
        presentedSheet = nil
    }

    func pushPendingRouteIfNeeded() {
        if let route = pendingRoute {
            if case let .chat(id) = route { showConversation(id) }
            pendingRoute = nil
        }
    }
}
