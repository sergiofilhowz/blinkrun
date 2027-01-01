// What SwiftUI has for Translation: who wants a text translated, and the system's sheet for it

import SwiftUI
@_spi(Modules) import Translation

extension View {
    public nonisolated func translationTask(_ c: TranslationSession.Configuration?, action: @escaping (TranslationSession) async -> Void) -> some View { task(id: c) { if let c { await action(TranslationSession(_own: c)) } } }
    public nonisolated func translationTask(source: Locale.Language? = nil, target: Locale.Language? = nil, action: @escaping (TranslationSession) async -> Void) -> some View { translationTask(TranslationSession.Configuration(source: source, target: target), action: action) }
    public nonisolated func translationPresentation(isPresented: Binding<Bool>, text: String, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds), arrowEdge: Edge = .top, replacementAction: ((String) -> Void)? = nil) -> some View {
        onChange(of: isPresented.wrappedValue, initial: true) { _, now in if now { unready("the sheet of the translator") } }
    }
}
