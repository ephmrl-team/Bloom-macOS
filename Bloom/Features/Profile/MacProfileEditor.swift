import BloomCore
import SwiftUI
import UniformTypeIdentifiers

struct MacProfileEditor: View {
    @Environment(BloomManager.self) private var manager
    @Environment(\.dismiss) private var dismiss
    @State private var model: ProfileEditModel
    @State private var deleting = false

    init(user: User) {
        _model = State(initialValue: ProfileEditModel(user: user))
    }

    private var busy: Bool { model.isUploadingAvatar || model.isSaving }

    var body: some View {
        VStack(spacing: Theme.spacing.xl) {
            ToolbarTitle(title: "Edit profile")
            avatar
            Grid(alignment: .leading, horizontalSpacing: Theme.spacing.md, verticalSpacing: Theme.spacing.lg) {
                GridRow {
                    Text("Name")
                    TextField("Name", text: $model.displayName)
                }
                GridRow {
                    Text("Username")
                    TextField("Username", text: $model.username)
                        .autocorrectionDisabled()
                        .onChange(of: model.username) { _, value in model.username = value.lowercased() }
                }
                GridRow {
                    Text("About me")
                    TextField("Just some info about me...", text: $model.bio, axis: .vertical)
                        .lineLimit(2 ... 4)
                        .onChange(of: model.bio) { _, value in
                            model.bio = String(value.prefix(ProfileEditModel.bioLimit))
                        }
                }
            }
            .textFieldStyle(.roundedBorder)
            .controlSize(.large)
            buttons
        }
        .disabled(busy)
        .interactiveDismissDisabled(busy)
        .padding(Theme.spacing.xxl)
        .frame(width: Theme.Mac.sheet)
        .alert(item: $model.alert) { alert in
            Alert(title: Text(alert.title), message: alert.message.map { Text($0) }, dismissButton: .cancel(Text("OK")))
        }
        .fileImporter(isPresented: $model.isAvatarPickerPresented, allowedContentTypes: [.image]) { result in
            switch result {
            case let .success(url): updateAvatar(url)
            case .failure: model.alert = .avatarFailed
            }
        }
    }

    private var avatar: some View {
        VStack(spacing: Theme.spacing.md) {
            AvatarView(
                size: .xxl, image: model.avatar, thumbhash: model.avatarThumbhash, id: model.user.id,
                name: model.avatarName, seed: model.user.username
            )
            .overlay { if model.isUploadingAvatar { ProgressView() } }
            HStack {
                Button("Choose photo") { model.isAvatarPickerPresented = true }
                if model.avatar != nil {
                    Button("Delete photo", role: .destructive) { deleting = true }
                        .confirmationDialog("Delete photo?", isPresented: $deleting) {
                            Button("Delete", role: .destructive) { updateAvatar(nil) }
                        }
                }
            }
            .bloomGlassButton()
        }
    }

    private var buttons: some View {
        HStack {
            Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                .bloomGlassButton()
            Spacer()
            Button("Save") {
                Task {
                    if await model.save(using: manager) { dismiss() }
                }
            }
            .keyboardShortcut(.defaultAction)
            .bloomGlassButton(prominent: true)
        }
    }

    private func updateAvatar(_ url: URL?) {
        guard !busy else { return }
        model.isUploadingAvatar = true
        Task {
            defer { model.isUploadingAvatar = false }
            let updated: User?
            if let url {
                updated = await upload(url)
            } else {
                updated = await manager.deleteAvatar()
            }
            guard let updated else { model.alert = .avatarFailed; return }
            model.avatar = updated.avatar
            model.avatarThumbhash = updated.avatarThumbhash
        }
    }

    private func upload(_ url: URL) async -> User? {
        let processed = await Task.detached(priority: .userInitiated) { () -> ProcessedAvatar? in
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else { return nil }
            return AvatarProcessor.process(data: data)
        }.value
        guard let processed, let updated = await manager.updateAvatar(
            data: processed.data, contentType: "image/webp", thumbhash: processed.thumbhash
        ) else { return nil }
        if let identifier = updated.avatar {
            await AvatarImageStore.shared.store(data: processed.data, identifiers: [identifier])
        }
        return updated
    }
}
