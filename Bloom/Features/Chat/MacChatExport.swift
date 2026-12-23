import BloomCore
import SwiftUI
import UniformTypeIdentifiers

struct MacChatExport: View {
    let chatID: Int
    @Environment(BloomManager.self) private var manager
    @Environment(Router.self) private var router
    @State private var format = ChatExportFormat.json
    @State private var document: ExportDocument?
    @State private var count: Int?
    @State private var status: LocalizedStringKey?
    @State private var exporting = false

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.spacing.xxl) {
            ToolbarTitle(title: "Export chat history")
            ChatExportStatsView(format: $format, messageCount: count, fileSize: document?.data.count, status: status)
            HStack {
                if status == nil, document == nil { ProgressView().controlSize(.small) }
                Spacer()
                Button("Cancel", action: router.dismissModal).keyboardShortcut(.cancelAction)
                    .bloomGlassButton()
                Button("Export chat") { exporting = true }
                    .keyboardShortcut(.defaultAction)
                    .bloomGlassButton(prominent: true)
                    .disabled(document == nil)
            }
        }
        .padding(Theme.spacing.xxl)
        .frame(width: Theme.Mac.sheet)
        .task(id: format) { await prepare(format) }
        .fileExporter(
            isPresented: $exporting,
            document: document,
            contentType: format == .json ? .json : .plainText,
            defaultFilename: "Bloom.\(format.fileExtension)"
        ) { result in
            switch result {
            case .success: router.dismissModal()
            case .failure: status = "Couldn't prepare the file"
            }
        }
    }

    private func prepare(_ selected: ChatExportFormat) async {
        document = nil
        count = nil
        status = nil
        let store = [manager.activeMessagesStore, manager.lastMessagesStore]
            .compactMap { $0 }.first { $0.chatID == chatID } ?? manager.makeMessagesStore(chatID: chatID)
        let messages = await store.exportMessages()?.filter { !$0.isTyping }
        guard !Task.isCancelled else { return }
        guard let messages else { status = "Couldn't prepare the file"; return }
        count = messages.count
        guard !messages.isEmpty else { status = "This chat has no messages yet."; return }
        let title = store.chat?.macTitle ?? String(localized: "Chat")
        do {
            let data = try await Task.detached {
                let url = try ChatExport.file(title: title, format: selected, messages: messages)
                defer { ChatExport.removeFile(at: url) }
                return try Data(contentsOf: url)
            }.value
            guard !Task.isCancelled else { return }
            document = ExportDocument(data: data)
        } catch {
            if !Task.isCancelled { status = "Couldn't prepare the file" }
        }
    }

    private nonisolated struct ExportDocument: FileDocument {
        static var readableContentTypes: [UTType] { [.json, .plainText] }
        let data: Data

        init(data: Data) { self.data = data }

        init(configuration: ReadConfiguration) throws {
            guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
            self.data = data
        }

        func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
            FileWrapper(regularFileWithContents: data)
        }
    }
}
