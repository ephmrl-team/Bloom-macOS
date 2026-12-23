import BloomCore
import SwiftUI

@Observable
final class MacPeopleSearch {
    private(set) var users: [User] = []
    private(set) var loading = false
    private(set) var failed = false

    func find(_ query: String, manager: BloomManager) async {
        users = []
        failed = false
        loading = !query.isEmpty
        guard loading else { return }
        do {
            try await Task.sleep(for: .milliseconds(250))
            let matches = try await manager.searchUsers(query)
            guard !Task.isCancelled else { return }
            users = matches.filter { $0.id != manager.currentUser?.id }
        } catch {
            guard !Task.isCancelled else { return }
            failed = true
        }
        loading = false
    }
}

struct MacPeopleResults: View {
    let search: MacPeopleSearch
    let select: (User) -> Void

    var body: some View {
        if search.loading {
            ProgressView().controlSize(.small)
        } else if search.failed {
            Text("Couldn't load people")
        } else if search.users.isEmpty {
            Text("No people found")
        } else {
            ForEach(search.users, id: \.id) { user in
                NewMessageRowView(user: user) { select(user) }
            }
        }
    }
}
