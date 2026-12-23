import SwiftUI

extension View {
    func bloomSheets(_ router: Router) -> some View {
        modifier(BloomSheets(router: router))
    }
}

private struct BloomSheets: ViewModifier {
    @Bindable var router: Router

    func body(content: Content) -> some View {
        content.sheet(item: $router.presentedSheet, onDismiss: router.pushPendingRouteIfNeeded, content: modal)
    }

    @ViewBuilder private func modal(_ route: ModalRoute) -> some View {
        switch route {
        case .newMessage: MacRecipientPicker(messageID: nil)
        case let .forward(id): MacRecipientPicker(messageID: id)
        case let .chatExport(id): MacChatExport(chatID: id)
        case let .legalDocument(document): LegalDocumentView(document: document)
        case let .mnemonicQuiz(phrase):
            AuthMnemonicQuizView(phrase: phrase, onFinish: router.dismissModal)
                .frame(width: Theme.Mac.sheet, height: Theme.Mac.sheetHeight)
        }
    }
}
