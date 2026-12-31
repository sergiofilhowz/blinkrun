@_spi(Modules) import UIKit

// The keys of a keyboard on views of SwiftUI: whoever has the focus hears them first, then those around it, then the
// shortcuts of the screen.

extension KeyEquivalent {
    init?(_ k: UIKey) {
        let own: [UIKeyboardHIDUsage: KeyEquivalent] = [.keyboardUpArrow: .upArrow, .keyboardDownArrow: .downArrow, .keyboardLeftArrow: .leftArrow, .keyboardRightArrow: .rightArrow, .keyboardEscape: .escape, .keyboardDeleteOrBackspace: .delete, .keyboardDeleteForward: .deleteForward, .keyboardHome: .home, .keyboardEnd: .end, .keyboardPageUp: .pageUp, .keyboardPageDown: .pageDown, .keyboardTab: .tab, .keyboardReturnOrEnter: .return, .keypadEnter: .return, .keyboardSpacebar: .space]
        if let one = own[k.keyCode] { self = one == .tab && k.modifierFlags.contains(.shift) ? KeyEquivalent("\u{19}") : one; return }
        guard let c = k.charactersIgnoringModifiers.first ?? k.characters.first else { return nil }
        self.init(c)
    }
}
extension KeyEquivalent {
    /// What UIKit calls it.
    var input: String {
        let own: [KeyEquivalent: String] = [.upArrow: UIKeyCommand.inputUpArrow, .downArrow: UIKeyCommand.inputDownArrow, .leftArrow: UIKeyCommand.inputLeftArrow, .rightArrow: UIKeyCommand.inputRightArrow, .escape: UIKeyCommand.inputEscape, .home: UIKeyCommand.inputHome, .end: UIKeyCommand.inputEnd, .pageUp: UIKeyCommand.inputPageUp, .pageDown: UIKeyCommand.inputPageDown]
        return own[self] ?? String(character)
    }
}
extension UIKeyModifierFlags {
    init(_ m: EventModifiers) {
        self = []
        for (a, b) in [(EventModifiers.shift, UIKeyModifierFlags.shift), (.control, .control), (.option, .alternate), (.command, .command), (.capsLock, .alphaShift), (.numericPad, .numericPad)] where m.contains(a) { insert(b) }
    }
}
extension EventModifiers {
    init(_ f: UIKeyModifierFlags) {
        self = []
        for (a, b) in [(UIKeyModifierFlags.shift, EventModifiers.shift), (.control, .control), (.alternate, .option), (.command, .command), (.alphaShift, .capsLock), (.numericPad, .numericPad)] where f.contains(a) { insert(b) }
    }
}
extension Host {
    /// Whoever takes keys now: the node of the field that has the keyboard, or a view that has the focus by itself.
    var hearer: Node? {
        if let f = view.window?.holder as? UIView, f !== view {
            var found: Node?
            func look(_ b: Box) { if found != nil { return }; if let h = b as? HostedBox, f.isDescendant(of: h.view) { found = h.node } else { b.inside.forEach(look) } }
            look(root.box)
            if let found { return found }
        }
        return focused.flatMap { $0.gone ? nil : $0 }
    }

    /// Whether somebody took it.
    func key(_ p: UIPress, _ phase: KeyPress.Phases) -> Bool {
        guard let k = p.key, let name = KeyEquivalent(k) else { return false }
        let press = KeyPress(phase: phase, key: name, characters: k.characters, modifiers: EventModifiers(k.modifierFlags))
        if let from = hearer {
            for n in [from] + from.ups() {
                guard let said = (n as? any Told)?.keyed else { continue }
                switch hears(said, press) { case .handled: return true; case .ignored: continue }
            }
        }
        return phase == .down && shortcut(press)
    }
    private func hears(_ v: [Any], _ p: KeyPress) -> KeyPress.Result {
        var phases: KeyPress.Phases = [.down, .repeat]
        for one in v.dropLast() {
            switch one {
            case let k as KeyEquivalent: if k != p.key || !p.modifiers.subtracting([.numericPad, .capsLock]).isEmpty && v.count == 2 { return .ignored }
            case let all as Set<KeyEquivalent>: if !all.contains(p.key) { return .ignored }
            case let set as CharacterSet: if p.characters.isEmpty || !p.characters.unicodeScalars.allSatisfy(set.contains) { return .ignored }
            case let f as KeyPress.Phases: phases = f
            default: break
            }
        }
        guard phases.contains(p.phase) else { return .ignored }
        if let f = v.last as? () -> KeyPress.Result { return f() }
        return (v.last as? (KeyPress) -> KeyPress.Result)?(p) ?? .ignored
    }
    /// The shortcuts that can be pressed now, each with the button that it presses: of two that are the same, the first.
    private var shortcuts: [(said: KeyboardShortcut, on: any Pressed)] {
        var all: [(said: KeyboardShortcut, on: any Pressed)] = []
        root.each { n in
            guard let s = (n as? any Told)?.shortcut, !all.contains(where: { $0.said == s }) else { return }
            var q: (any Pressed)?
            n.each { if q == nil { q = $0 as? any Pressed } }
            if let q, !q.isOff, shows(q) { all.append((s, q)) }
        }
        return all
    }
    private func shortcut(_ p: KeyPress) -> Bool {
        let held = p.modifiers.subtracting([.numericPad, .capsLock])
        guard let it = shortcuts.first(where: { ($0.said.key == p.key || $0.said.key.character.lowercased() == p.key.character.lowercased()) && $0.said.modifiers == held }) else { return false }
        it.on.fire()
        return true
    }
    /// The same as UIKit asks for them.
    static let pressing = Selector("_performShortcutKeyCommand:")
    var commands: [UIKeyCommand] { shortcuts.map { UIKeyCommand(input: $0.said.key.input, modifierFlags: UIKeyModifierFlags($0.said.modifiers), action: Self.pressing) } }
    func press(_ c: UIKeyCommand) { shortcuts.first { $0.said.key.input == c.input && UIKeyModifierFlags($0.said.modifiers) == c.modifierFlags }?.on.fire() }
    /// Gives the focus to a view that isn't a field, or takes it away.
    func focus(_ n: Node?) {
        guard focused !== n else { return }
        focused = n
        if n != nil { _ = view.becomeFirstResponder() } else if view.isFirstResponder { _ = view.resignFirstResponder() }
        view.setNeedsLayout()
    }
    func presses(_ all: Set<UIPress>, _ phase: KeyPress.Phases) -> Set<UIPress> { all.filter { !key($0, phase) } }
}
extension Node {
    /// A view under it that said it can have the focus.
    var focusSeat: Node? { var found: Node?; each { if found == nil, ($0 as? any Told)?.seats == true { found = $0 } }; return found }
}
