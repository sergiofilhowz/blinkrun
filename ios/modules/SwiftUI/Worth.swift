import UIKit

// Fields of numbers, dates and whatever else has a format or a formatter.

extension TextField {
    // Words that can't be read leave the value as it is. Of an optional, none at all take it away.
    private nonisolated init<F: ParseableFormatStyle>(_ v: Binding<F.FormatInput>, _ f: F, _ prompt: Text?, _ label: Label) where F.FormatOutput == String {
        self.init(text: .constant(""), prompt: prompt) { label }
        told = FieldTold(worth: FieldWorth(words: { f.format(v.wrappedValue) }, take: { if let n = try? f.parseStrategy.parse($0) { v.wrappedValue = n } }))
    }
    private nonisolated init<F: ParseableFormatStyle>(maybe v: Binding<F.FormatInput?>, _ f: F, _ prompt: Text?, _ label: Label) where F.FormatOutput == String {
        self.init(text: .constant(""), prompt: prompt) { label }
        told = FieldTold(worth: FieldWorth(words: { v.wrappedValue.map(f.format) ?? "" }, take: { if $0.isEmpty { v.wrappedValue = nil } else if let n = try? f.parseStrategy.parse($0) { v.wrappedValue = n } }))
    }
    private nonisolated init<V>(_ v: Binding<V>, formatter f: Formatter, _ prompt: Text?, _ label: Label) {
        self.init(text: .constant(""), prompt: prompt) { label }
        told = FieldTold(worth: FieldWorth(words: { f.string(for: v.wrappedValue) ?? "" }, take: {
            var out: AnyObject?
            if f.getObjectValue(&out, for: $0, errorDescription: nil), let n = out as? V { v.wrappedValue = n }
        }, atOnce: false))
    }
    public nonisolated init<F: ParseableFormatStyle>(value: Binding<F.FormatInput>, format: F, prompt: Text? = nil, @ViewBuilder label: () -> Label) where F.FormatOutput == String { self.init(value, format, prompt, label()) }
    public nonisolated init<F: ParseableFormatStyle>(value: Binding<F.FormatInput?>, format: F, prompt: Text? = nil, @ViewBuilder label: () -> Label) where F.FormatOutput == String { self.init(maybe: value, format, prompt, label()) }
    public nonisolated init<V>(value: Binding<V>, formatter: Formatter, prompt: Text? = nil, @ViewBuilder label: () -> Label) { self.init(value, formatter: formatter, prompt, label()) }
}
extension TextField where Label == Text {
    public nonisolated init<F: ParseableFormatStyle>(_ k: LocalizedStringKey, value: Binding<F.FormatInput>, format: F, prompt: Text? = nil) where F.FormatOutput == String { self.init(value, format, prompt, Text(k)) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, F: ParseableFormatStyle>(_ s: S, value: Binding<F.FormatInput>, format: F, prompt: Text? = nil) where F.FormatOutput == String { self.init(value, format, prompt, Text(s)) }
    public nonisolated init<F: ParseableFormatStyle>(_ k: LocalizedStringKey, value: Binding<F.FormatInput?>, format: F, prompt: Text? = nil) where F.FormatOutput == String { self.init(maybe: value, format, prompt, Text(k)) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, F: ParseableFormatStyle>(_ s: S, value: Binding<F.FormatInput?>, format: F, prompt: Text? = nil) where F.FormatOutput == String { self.init(maybe: value, format, prompt, Text(s)) }
    public nonisolated init<V>(_ k: LocalizedStringKey, value: Binding<V>, formatter: Formatter, prompt: Text? = nil) { self.init(value, formatter: formatter, prompt, Text(k)) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, V>(_ s: S, value: Binding<V>, formatter: Formatter, prompt: Text? = nil) { self.init(value, formatter: formatter, prompt, Text(s)) }
    public nonisolated init<V>(_ k: LocalizedStringKey, value: Binding<V>, formatter: Formatter, onEditingChanged: @escaping (Bool) -> Void, onCommit: @escaping () -> Void = {}) { self.init(value, formatter: formatter, nil, Text(k)); (told!.editing, told!.commit) = (onEditingChanged, onCommit) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, V>(_ s: S, value: Binding<V>, formatter: Formatter, onEditingChanged: @escaping (Bool) -> Void, onCommit: @escaping () -> Void = {}) { self.init(value, formatter: formatter, nil, Text(s)); (told!.editing, told!.commit) = (onEditingChanged, onCommit) }
}
