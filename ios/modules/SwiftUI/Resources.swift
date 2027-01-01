// All that is given a key for its words, given a resource: `Text(.greeting)`, `Button(LocalizedStringResource("Go")) {}`.

extension View {
    @_disfavoredOverload public nonisolated func accessibilityLabel(_ k: LocalizedStringResource) -> some View { accessibilityLabel(LocalizedStringKey(k)) }
    @_disfavoredOverload public nonisolated func accessibilityHint(_ k: LocalizedStringResource) -> some View { accessibilityHint(LocalizedStringKey(k)) }
    @_disfavoredOverload public nonisolated func accessibilityValue(_ k: LocalizedStringResource) -> some View { accessibilityValue(LocalizedStringKey(k)) }
    @_disfavoredOverload public nonisolated func accessibilityAction(named k: LocalizedStringResource, _ f: @escaping () -> Void) -> some View { accessibilityAction(named: LocalizedStringKey(k), f) }
    @_disfavoredOverload public nonisolated func badge(_ k: LocalizedStringResource) -> some View { badge(LocalizedStringKey(k)) }
    @_disfavoredOverload public nonisolated func help(_ k: LocalizedStringResource) -> some View { help(LocalizedStringKey(k)) }
    @_disfavoredOverload public nonisolated func alert<A: View>(_ k: LocalizedStringResource, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A) -> some View { alert(LocalizedStringKey(k), isPresented: isPresented, actions: actions) }
    @_disfavoredOverload public nonisolated func alert<A: View, M: View>(_ k: LocalizedStringResource, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { alert(LocalizedStringKey(k), isPresented: isPresented, actions: actions, message: message) }
    @_disfavoredOverload public nonisolated func alert<A: View, M: View, T>(_ k: LocalizedStringResource, isPresented: Binding<Bool>, presenting: T?, @ViewBuilder actions: (T) -> A, @ViewBuilder message: (T) -> M) -> some View { alert(LocalizedStringKey(k), isPresented: isPresented, presenting: presenting, actions: actions, message: message) }
    @_disfavoredOverload public nonisolated func confirmationDialog<A: View>(_ k: LocalizedStringResource, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A) -> some View { confirmationDialog(LocalizedStringKey(k), isPresented: isPresented, titleVisibility: titleVisibility, actions: actions) }
    @_disfavoredOverload public nonisolated func confirmationDialog<A: View, M: View>(_ k: LocalizedStringResource, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { confirmationDialog(LocalizedStringKey(k), isPresented: isPresented, titleVisibility: titleVisibility, actions: actions, message: message) }
    @_disfavoredOverload public nonisolated func navigationTitle(_ k: LocalizedStringResource) -> some View { navigationTitle(LocalizedStringKey(k)) }
    @_disfavoredOverload public nonisolated func navigationSubtitle(_ k: LocalizedStringResource) -> some View { navigationSubtitle(LocalizedStringKey(k)) }
    @_disfavoredOverload public nonisolated func navigationBarTitle(_ k: LocalizedStringResource) -> some View { navigationBarTitle(LocalizedStringKey(k)) }
    @_disfavoredOverload public nonisolated func navigationBarTitle(_ k: LocalizedStringResource, displayMode: NavigationBarItem.TitleDisplayMode) -> some View { navigationBarTitle(LocalizedStringKey(k), displayMode: displayMode) }
    @_disfavoredOverload public nonisolated func searchable(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringResource) -> some View { searchable(text: text, placement: placement, prompt: LocalizedStringKey(prompt)) }
    @_disfavoredOverload public nonisolated func searchable(text: Binding<String>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringResource) -> some View { searchable(text: text, isPresented: isPresented, placement: placement, prompt: LocalizedStringKey(prompt)) }
}
extension CommandMenu {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, @ViewBuilder content: () -> Content) { self.init(LocalizedStringKey(k), content: content) }
}
extension Button where Label == Text {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, role: ButtonRole? = nil, action: @escaping @MainActor () -> Void) { self.init(LocalizedStringKey(k), role: role, action: action) }
}
extension Button where Label == SwiftUI.Label<Text, Image> {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, systemImage: String, role: ButtonRole? = nil, action: @escaping @MainActor () -> Void) { self.init(LocalizedStringKey(k), systemImage: systemImage, role: role, action: action) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, image: ImageResource, role: ButtonRole? = nil, action: @escaping @MainActor () -> Void) { self.init(LocalizedStringKey(k), image: image, role: role, action: action) }
}
extension Label where Title == Text, Icon == Image {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, systemImage: String) { self.init(LocalizedStringKey(k), systemImage: systemImage) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, image: String) { self.init(LocalizedStringKey(k), image: image) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, image: ImageResource) { self.init(LocalizedStringKey(k), image: image) }
}
extension Toggle where Label == SwiftUI.Label<Text, Image> {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, systemImage: String, isOn: Binding<Bool>) { self.init(LocalizedStringKey(k), systemImage: systemImage, isOn: isOn) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, image: ImageResource, isOn: Binding<Bool>) { self.init(LocalizedStringKey(k), image: image, isOn: isOn) }
}
extension Toggle where Label == Text {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, isOn: Binding<Bool>) { self.init(LocalizedStringKey(k), isOn: isOn) }
}
extension Picker where Label == Text {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, selection: Binding<Selection>, @ViewBuilder content: () -> Content) { self.init(LocalizedStringKey(k), selection: selection, content: content) }
}
extension DatePicker where Label == Text {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, selection: Binding<Date>, displayedComponents: Components = [.hourAndMinute, .date]) { self.init(LocalizedStringKey(k), selection: selection, displayedComponents: displayedComponents) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, selection: Binding<Date>, in r: ClosedRange<Date>, displayedComponents: Components = [.hourAndMinute, .date]) { self.init(LocalizedStringKey(k), selection: selection, in: r, displayedComponents: displayedComponents) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, selection: Binding<Date>, in r: PartialRangeFrom<Date>, displayedComponents: Components = [.hourAndMinute, .date]) { self.init(LocalizedStringKey(k), selection: selection, in: r, displayedComponents: displayedComponents) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, selection: Binding<Date>, in r: PartialRangeThrough<Date>, displayedComponents: Components = [.hourAndMinute, .date]) { self.init(LocalizedStringKey(k), selection: selection, in: r, displayedComponents: displayedComponents) }
}
extension Stepper where Label == Text {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, onIncrement: (() -> Void)?, onDecrement: (() -> Void)?) { self.init(LocalizedStringKey(k), onIncrement: onIncrement, onDecrement: onDecrement) }
    @_disfavoredOverload public nonisolated init<V: Strideable>(_ k: LocalizedStringResource, value: Binding<V>, step: V.Stride = 1) { self.init(LocalizedStringKey(k), value: value, step: step) }
    @_disfavoredOverload public nonisolated init<V: Strideable>(_ k: LocalizedStringResource, value: Binding<V>, in r: ClosedRange<V>, step: V.Stride = 1) { self.init(LocalizedStringKey(k), value: value, in: r, step: step) }
}
extension TextField where Label == Text {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, text: Binding<String>, prompt: Text? = nil, axis: Axis = .horizontal) { self.init(LocalizedStringKey(k), text: text, prompt: prompt, axis: axis) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, text: Binding<String>, selection: Binding<TextSelection?>, prompt: Text? = nil, axis: Axis? = nil) { self.init(LocalizedStringKey(k), text: text, selection: selection, prompt: prompt, axis: axis) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, text: Binding<String>, onEditingChanged: @escaping (Bool) -> Void, onCommit: @escaping () -> Void = {}) { self.init(LocalizedStringKey(k), text: text, onEditingChanged: onEditingChanged, onCommit: onCommit) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, text: Binding<String>, onCommit: @escaping () -> Void) { self.init(LocalizedStringKey(k), text: text, onCommit: onCommit) }
    @_disfavoredOverload public nonisolated init<F: ParseableFormatStyle>(_ k: LocalizedStringResource, value: Binding<F.FormatInput>, format: F, prompt: Text? = nil) where F.FormatOutput == String { self.init(LocalizedStringKey(k), value: value, format: format, prompt: prompt) }
    @_disfavoredOverload public nonisolated init<F: ParseableFormatStyle>(_ k: LocalizedStringResource, value: Binding<F.FormatInput?>, format: F, prompt: Text? = nil) where F.FormatOutput == String { self.init(LocalizedStringKey(k), value: value, format: format, prompt: prompt) }
    @_disfavoredOverload public nonisolated init<V>(_ k: LocalizedStringResource, value: Binding<V>, formatter: Formatter, prompt: Text? = nil) { self.init(LocalizedStringKey(k), value: value, formatter: formatter, prompt: prompt) }
    @_disfavoredOverload public nonisolated init<V>(_ k: LocalizedStringResource, value: Binding<V>, formatter: Formatter, onEditingChanged: @escaping (Bool) -> Void, onCommit: @escaping () -> Void = {}) { self.init(LocalizedStringKey(k), value: value, formatter: formatter, onEditingChanged: onEditingChanged, onCommit: onCommit) }
}
extension SecureField where Label == Text {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, text: Binding<String>, prompt: Text? = nil) { self.init(LocalizedStringKey(k), text: text, prompt: prompt) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, text: Binding<String>, onCommit: @escaping () -> Void) { self.init(LocalizedStringKey(k), text: text, onCommit: onCommit) }
}
extension Menu where Label == SwiftUI.Label<Text, Image> {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, systemImage: String, @ViewBuilder content: () -> Content) { self.init(LocalizedStringKey(k), systemImage: systemImage, content: content) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, image: ImageResource, @ViewBuilder content: () -> Content) { self.init(LocalizedStringKey(k), image: image, content: content) }
}
extension Menu where Label == Text {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, @ViewBuilder content: () -> Content) { self.init(LocalizedStringKey(k), content: content) }
}
extension Menu {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, @ViewBuilder content: () -> Content, primaryAction: @escaping () -> Void) where Label == Text { self.init(LocalizedStringKey(k), content: content, primaryAction: primaryAction) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, systemImage: String, @ViewBuilder content: () -> Content, primaryAction: @escaping () -> Void) where Label == SwiftUI.Label<Text, Image> { self.init(LocalizedStringKey(k), systemImage: systemImage, content: content, primaryAction: primaryAction) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, image: ImageResource, @ViewBuilder content: () -> Content, primaryAction: @escaping () -> Void) where Label == SwiftUI.Label<Text, Image> { self.init(LocalizedStringKey(k), image: image, content: content, primaryAction: primaryAction) }
}
extension Link where Label == Text {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, destination: URL) { self.init(LocalizedStringKey(k), destination: destination) }
}
extension ShareLink where Label == DefaultShareLinkLabel {
    @_disfavoredOverload public nonisolated init<T: Transferable>(_ k: LocalizedStringResource, item: T, subject: Text? = nil, message: Text? = nil) { self.init(LocalizedStringKey(k), item: item, subject: subject, message: message) }
    @_disfavoredOverload public nonisolated init<T: Transferable, I, J>(_ k: LocalizedStringResource, item: T, subject: Text? = nil, message: Text? = nil, preview: SharePreview<I, J>) { self.init(LocalizedStringKey(k), item: item, subject: subject, message: message, preview: preview) }
}
extension ProgressView where Now == EmptyView {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource) where Label == Text { self.init(LocalizedStringKey(k)) }
    @_disfavoredOverload public nonisolated init<V: BinaryFloatingPoint>(_ k: LocalizedStringResource, value: V?, total: V = 1) where Label == Text { self.init(LocalizedStringKey(k), value: value, total: total) }
}
extension GroupBox where Label == Text {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, @ViewBuilder content: () -> Content) { self.init(LocalizedStringKey(k), content: content) }
}
extension DisclosureGroup where Label == Text {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, @ViewBuilder content: @escaping () -> Content) { self.init(LocalizedStringKey(k), content: content) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, isExpanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content) { self.init(LocalizedStringKey(k), isExpanded: isExpanded, content: content) }
}
extension Section where Parent == Text, Footer == EmptyView, Content: View {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, @ViewBuilder content: () -> Content) { self.init(LocalizedStringKey(k), content: content) }
}
extension NavigationLink where Label == Text {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, isActive: Binding<Bool>, @ViewBuilder destination: () -> Destination) { self.init(LocalizedStringKey(k), isActive: isActive, destination: destination) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, destination: Destination, isActive: Binding<Bool>) { self.init(LocalizedStringKey(k), destination: destination, isActive: isActive) }
    @_disfavoredOverload public nonisolated init<V: Hashable>(_ k: LocalizedStringResource, tag: V, selection: Binding<V?>, @ViewBuilder destination: () -> Destination) { self.init(LocalizedStringKey(k), tag: tag, selection: selection, destination: destination) }
    @_disfavoredOverload public nonisolated init<V: Hashable>(_ k: LocalizedStringResource, destination: Destination, tag: V, selection: Binding<V?>) { self.init(LocalizedStringKey(k), destination: destination, tag: tag, selection: selection) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, @ViewBuilder destination: () -> Destination) { self.init(LocalizedStringKey(k), destination: destination) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, destination: Destination) { self.init(LocalizedStringKey(k), destination: destination) }
}
extension NavigationLink where Label == Text, Destination == Never {
    @_disfavoredOverload public nonisolated init<P: Hashable>(_ k: LocalizedStringResource, value: P?) { self.init(LocalizedStringKey(k), value: value) }
}
extension ContentUnavailableView where L == SwiftUI.Label<Text, Image>, D == Text?, A == EmptyView {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, systemImage: String, description: Text? = nil) { self.init(LocalizedStringKey(k), systemImage: systemImage, description: description) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, image: ImageResource, description: Text? = nil) { self.init(LocalizedStringKey(k), image: image, description: description) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, image: String, description: Text? = nil) { self.init(LocalizedStringKey(k), image: image, description: description) }
}
extension ColorPicker where Label == Text {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, selection: Binding<Color>, supportsOpacity: Bool = true) { self.init(LocalizedStringKey(k), selection: selection, supportsOpacity: supportsOpacity) }
}
extension LabeledContent where Label == Text {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, @ViewBuilder content: () -> Content) { self.init(LocalizedStringKey(k), content: content) }
}
extension LabeledContent where Label == Text, Content == Text {
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ k: LocalizedStringResource, value: S) { self.init(LocalizedStringKey(k), value: value) }
    @_disfavoredOverload public nonisolated init<F: FormatStyle>(_ k: LocalizedStringResource, value: F.FormatInput, format: F) where F.FormatInput: Equatable, F.FormatOutput == String { self.init(LocalizedStringKey(k), value: value, format: format) }
}
extension TabSection where Header == Text, Content: View, Footer == EmptyView {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, @TabContentBuilder content: () -> Content) { self.init(LocalizedStringKey(k), content: content) }
}
extension Picker where Label == SwiftUI.Label<Text, Image> {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, systemImage: String, selection: Binding<Selection>, @ViewBuilder content: () -> Content) { self.init(LocalizedStringKey(k), systemImage: systemImage, selection: selection, content: content) }
}
extension Section where Parent == Text, Content: View, Footer == EmptyView {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, isExpanded: Binding<Bool>, @ViewBuilder content: () -> Content) { self.init(LocalizedStringKey(k), isExpanded: isExpanded, content: content) }
}
extension Tab where Label == SwiftUI.Label<Text, Image> {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, systemImage: String, value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(LocalizedStringKey(k), systemImage: systemImage, value: value, role: role, content: content) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, image: String, value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(LocalizedStringKey(k), image: image, value: value, role: role, content: content) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, image: ImageResource, value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(LocalizedStringKey(k), image: image, value: value, role: role, content: content) }
}
extension Tab where Value == Never, Label == SwiftUI.Label<Text, Image> {
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, systemImage: String, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(LocalizedStringKey(k), systemImage: systemImage, role: role, content: content) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, image: String, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(LocalizedStringKey(k), image: image, role: role, content: content) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, image: ImageResource, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(LocalizedStringKey(k), image: image, role: role, content: content) }
}
