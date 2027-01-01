import SwiftUI
import UniformTypeIdentifiers

/// What is taken up by a long press and let go over something else, with all that the app is told on the way.
@MainActor @Observable final class DragLog {
    private(set) var lines: [String] = []
    @ObservationIgnored private var start: Date?
    @ObservationIgnored private var all: [String] = []
    /// `often` is only counted, and only where a file is asked for is it written with its time.
    func say(_ s: String, often: Bool = false) {
        let now = Date(), from = start ?? now
        start = from
        all.append(String(format: "%.3f ", now.timeIntervalSince(from)) + s)
        if !often { lines.append(s) }
        let env = ProcessInfo.processInfo.environment
        if let folder = env["MEASURE"] { try? all.joined(separator: "\n").write(to: URL(fileURLWithPath: folder + "/\(env["WHOLE"] ?? "drags").txt"), atomically: true, encoding: .utf8) }
    }
    static func at(_ p: CGPoint) -> String { String(format: "%.1f,%.1f", p.x, p.y) }
}
private struct Tile: View {
    let name: String, color: Color
    var body: some View { Text(name).foregroundStyle(.white).frame(width: 110, height: 60).background(color, in: .rect(cornerRadius: 12)) }
}
private struct Target: DropDelegate {
    let name: String, log: DragLog, says: DropProposal?
    var takes = true
    func validateDrop(info: DropInfo) -> Bool { log.say("\(name) asked"); return takes }
    func dropEntered(info: DropInfo) { log.say("\(name) entered \(DragLog.at(info.location))") }
    func dropUpdated(info: DropInfo) -> DropProposal? { log.say("\(name) over \(DragLog.at(info.location))", often: true); return says }
    func dropExited(info: DropInfo) { log.say("\(name) left") }
    func performDrop(info: DropInfo) -> Bool { log.say("\(name) gets \(info.itemProviders(for: [.text]).count) at \(DragLog.at(info.location))"); return true }
}
struct DragsScreen: View {
    let kind: Int
    @State private var log = DragLog()
    @State private var near = false
    @State private var also = false
    @State private var text = "some words"
    @State private var more = "some more words"
    private func box(_ name: String, _ on: Bool = false) -> some View { Text(name).frame(width: 110, height: 90).background(on ? Color.green : Color(white: 0.85), in: .rect(cornerRadius: 12)) }
    private func say(_ name: String, _ v: String) -> String { log.say("\(name) given"); return v }
    private func provider(_ name: String) -> NSItemProvider { log.say("\(name) given"); return NSItemProvider(object: name as NSString) }
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            switch kind {
            case 0: sources; targets
            case 1: others; proposals
            case 2: listed
            case 3: nested
            default: fields
            }
            Text(log.lines.suffix(14).joined(separator: "\n")).font(.system(size: 12)).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .padding(16)
    }
    private var sources: some View {
        HStack(spacing: 16) {
            Tile(name: "One", color: .blue).draggable(say("One", "one"))
            Tile(name: "Two", color: .red).draggable(say("Two", "two")) { Text("Preview").padding(8).background(.yellow) }
            Tile(name: "Three", color: .purple).onDrag { provider("Three") }
        }
    }
    private var targets: some View {
        HStack(spacing: 16) {
            box("Strings", near).dropDestination(for: String.self) { all, at in log.say("Strings get \(all) at \(DragLog.at(at))"); return true } isTargeted: { log.say("Strings \($0)"); near = $0 }
            box("Texts", also).onDrop(of: [.text], isTargeted: Binding(get: { also }, set: { log.say("Texts \($0)"); also = $0 })) { all, at in log.say("Texts get \(all.count) at \(DragLog.at(at))"); return true }
            box("Links").dropDestination(for: URL.self) { all, _ in log.say("Links get \(all.count)"); return true } isTargeted: { log.say("Links \($0)") }
        }
    }
    private var others: some View {
        HStack(spacing: 16) {
            Button { log.say("tapped") } label: { Tile(name: "Button", color: .blue) }.draggable(say("Button", "button"))
            Tile(name: "Tapped", color: .red).onTapGesture { log.say("tapped") }.draggable(say("Tapped", "tapped"))
            Tile(name: "Menu", color: .purple).contextMenu { Button("Copy") {} }.draggable(say("Menu", "menu"))
        }
    }
    private var proposals: some View {
        VStack(spacing: 12) {
            HStack(spacing: 16) {
                box("Nothing").onDrop(of: [.text], delegate: Target(name: "Nothing", log: log, says: nil))
                box("Copy").onDrop(of: [.text], delegate: Target(name: "Copy", log: log, says: DropProposal(operation: .copy)))
                box("Move").onDrop(of: [.text], delegate: Target(name: "Move", log: log, says: DropProposal(operation: .move)))
            }
            HStack(spacing: 16) {
                box("Forbidden").onDrop(of: [.text], delegate: Target(name: "Forbidden", log: log, says: DropProposal(operation: .forbidden)))
                box("Cancel").onDrop(of: [.text], delegate: Target(name: "Cancel", log: log, says: DropProposal(operation: .cancel)))
                box("Refused").onDrop(of: [.text], delegate: Target(name: "Refused", log: log, says: nil, takes: false))
            }
        }
    }
    private var listed: some View {
        List {
            ForEach(["Apple", "Pear", "Plum"], id: \.self) { s in
                Text(s).draggable(say(s, s)).dropDestination(for: String.self) { all, at in log.say("\(s) get \(all) at \(DragLog.at(at))"); return all.first != s } isTargeted: { log.say("\(s) \($0)") }
            }
            Text("Here").dropDestination(for: String.self) { all, at in log.say("Here get \(all) at \(DragLog.at(at))"); return true } isTargeted: { log.say("Here \($0)") }
        }
        .frame(height: 320).padding(.horizontal, -16)
    }
    /// A field takes words by itself, and a target that is nowhere seen has its room all the same.
    private var fields: some View {
        VStack(spacing: 20) {
            sources
            TextField("Write", text: $text).textFieldStyle(.roundedBorder)
            TextEditor(text: $more).frame(height: 90).border(.gray)
            HStack { Text("Left"); Spacer(); Text("Right") }.frame(height: 70)
                .dropDestination(for: String.self) { all, at in log.say("Clear get \(all) at \(DragLog.at(at))"); return true } isTargeted: { log.say("Clear \($0)") }
        }
        .onChange(of: text) { log.say("field: \(text)") }
        .onChange(of: more) { log.say("editor: \(more)") }
    }
    private var nested: some View {
        VStack(spacing: 20) {
            sources
            box("Inner").dropDestination(for: String.self) { all, at in log.say("Inner get \(all) at \(DragLog.at(at))"); return false } isTargeted: { log.say("Inner \($0)") }
                .frame(width: 300, height: 200).background(Color(white: 0.95))
                .dropDestination(for: String.self) { all, at in log.say("Outer get \(all) at \(DragLog.at(at))"); return true } isTargeted: { log.say("Outer \($0)") }
        }
    }
}
