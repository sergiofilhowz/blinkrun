import Foundation

// What a phone offers for words that are chosen, and the bar of menus that it builds though none is ever seen: each as one tree with names, which everybody from who has the
// focus to the app may change (UIResponder.buildMenu). All of it is always in there; only what somebody can do is offered in the end. Apple's own trees, as an app is told of them.

/// Something that the system does by itself, which isn't here.
final class SystemCommand: UICommand {
    let what: String
    init(_ title: String, _ symbol: String?, _ name: String, _ what: String) { self.what = what; super.init(title: title, image: symbol.flatMap { UIImage(systemName: $0) }, action: Selector(name)) }
    public required init?(coder: NSCoder) { unready("a command out of an archive") }
    override func bare(_ a: Selector) -> UICommand { let c = SystemCommand(title, nil, a.name, what); c.image = image; return c }
    func goes() -> Never { unready(what) }
}

/// A key of the system's own, which whoever has the focus knows by itself.
final class SystemKey: UIKeyCommand {}

@MainActor enum EditMenu {
    private static func command(_ title: String, _ symbol: String?, _ name: String) -> UICommand { UICommand(title: title, image: symbol.flatMap { UIImage(systemName: $0) }, action: Selector(name)) }
    private static func key(_ title: String, _ symbol: String?, _ name: String, _ k: String, _ m: UIKeyModifierFlags = .command) -> UIKeyCommand { SystemKey(title: title, image: symbol.flatMap { UIImage(systemName: $0) }, action: Selector(name), input: k, modifierFlags: m) }
    private static func group(_ i: UIMenu.Identifier?, _ all: [UIMenuElement], _ title: String = "", size: UIMenu.ElementSize = .automatic) -> UIMenu { UIMenu(title: title, identifier: i, options: .displayInline, preferredElementSize: size, children: all) }
    private static func menu(_ i: UIMenu.Identifier, _ title: String, _ symbol: String? = nil, _ all: [UIMenuElement]) -> UIMenu { UIMenu(title: title, image: symbol.flatMap { UIImage(systemName: $0) }, identifier: i, children: all) }
    private static var styles: [UIMenuElement] { [key(String(system: "Bold"), "bold", "toggleBoldface:", "b"), key(String(system: "Italic"), "italic", "toggleItalics:", "i"), key(String(system: "Underline"), "underline", "toggleUnderline:", "u")] }

    /// What is offered for words, whoever has them. `fills`: they can be written in, and the system could fill them in.
    static func words(fills: Bool) -> [UIMenuElement] {
        let edits: [UIMenuElement] = [
            key(String(system: "Cut"), "scissors", "cut:", "x"), key(String(system: "Copy"), "doc.on.doc", "copy:", "c"), key(String(system: "Paste"), "doc.on.clipboard", "paste:", "v"),
            UICommand(title: String(system: "Delete"), image: UIImage(systemName: "trash"), action: Selector("delete:"), attributes: .destructive),
            command(String(system: "Select"), "character.cursor.ibeam", "select:"), key(String(system: "Select All"), "character.textbox", "selectAll:", "a"),
        ]
        let autoFill = menu(.autoFill, String(system: "AutoFill"), "rectangle.and.pencil.and.ellipsis", [group(nil, fills ? [Menus.later(String(system: "AutoFill"), "rectangle.and.pencil.and.ellipsis", "filling in by the system")] : [])])
        // In other languages these aren't known yet.
        let known = Bundle.main.preferredLocalizations.first?.hasPrefix("en") != false
        let format = known ? [group(.textStyle, styles), group(.writingDirection, [command("Right to Left", nil, "makeTextWritingDirectionRightToLeft:"), command("Left to Right", nil, "makeTextWritingDirectionLeftToRight:")], "Writing Direction")] : [UIDeferredMenuElement { _ in unready("bold and italic words in a menu, in this language") as Void }]
        return [
            group(.standardEdit, edits, size: .medium),
            group(.replace, [SystemCommand(String(system: "Replace…"), "character.cursor.ibeam", "promptForReplace:", "other words for a chosen one"), command("Writing Tools", "apple.writing.tools", "showWritingTools:"), autoFill]),
            group(.open, []),
            menu(.format, String(system: "Format"), "bold.italic.underline", format),
            group(.lookup, [
                SystemCommand(String(system: "Look Up"), "info.circle", "_define:", "looking up a word"), SystemCommand(String(system: "Translate"), "translate", "_translate:", "a translation"),
                SystemCommand(String(system: "Search Web"), "magnifyingglass", "_searchWeb:", "a search in the web for a word"),
            ]),
            group(.learn, [SystemCommand("Learn…", nil, "addShortcut:", "a word that the keyboard learns")]),
            group(.speech, [SystemCommand("Speak", nil, "_accessibilitySpeak:", "words that are spoken")], "Speech"),
            group(.share, [SystemCommand(String(system: "Share…"), "square.and.arrow.up", "share:", "sharing a word")]),
        ]
    }

    /// The bar of menus, without what an app has to ask for.
    static func bar(_ name: String) -> [UIMenuElement] {
        func app(_ i: UIMenu.Identifier, _ all: [UIMenuElement] = []) -> UIMenu { group(i, all) }
        let find = menu(.find, "Find", nil, [group(.findPanel, [key("Find", nil, "find:", "f"), key("Find & Replace", nil, "findAndReplace:", "f", [.command, .alternate]), key("Find Next", nil, "findNext:", "g"), key("Find Previous", nil, "findPrevious:", "g", [.command, .shift])]), key("Use Selection for Find", nil, "useSelectionForFind:", "e")])
        return [
            menu(.application, name, nil, [app(.about), app(.preferences, [key("\(name) Settings…", nil, "orderFrontPreferencesPanel:", ",")]), menu(.services, "Services", nil, []), app(.hide), app(.quit)]),
            menu(.file, "File", nil, [app(.newItem), app(.open), app(.close, [key("Close", nil, "performClose:", "w")]), app(.document), app(.print)]),
            menu(.edit, "Edit", nil, [
                app(.undoRedo, [key("Undo", nil, "undo:", "z"), key("Redo", nil, "redo:", "z", [.command, .shift])]),
                app(.standardEdit, [
                    key("Cut", "scissors", "cut:", "x"), key("Copy", "doc.on.doc", "copy:", "c"), key("Paste", "doc.on.clipboard", "paste:", "v"), key("Paste and Match Style", "clipboard", "pasteAndMatchStyle:", "v", [.command, .alternate, .shift]),
                    UICommand(title: "Delete", image: UIImage(systemName: "trash"), action: Selector("delete:"), attributes: .destructive), key("Select All", "character.textbox", "selectAll:", "a"),
                ]),
                group(nil, [find]),
                menu(.spelling, "Spelling and Grammar", nil, [app(.spellingPanel), app(.spellingOptions)]), menu(.substitutions, "Substitutions", nil, [app(.substitutionsPanel), group(nil, [])]), menu(.transformations, "Transformations", nil, []), menu(.speech, "Speech", nil, []),
            ]),
            menu(.format, "Format", nil, [
                menu(.font, "Font", nil, [group(.textStyle, styles, "Text Style"), app(.textSize, [key("Bigger", nil, "increaseSize:", "+"), key("Smaller", nil, "decreaseSize:", "-")]), app(.textColor), group(nil, [])]),
                menu(.text, "Text", nil, [
                    app(.alignment, [key("Align Left", "text.alignleft", "alignLeft:", "{"), key("Center", "text.aligncenter", "alignCenter:", "|"), command("Justify", "text.justify", "alignJustified:"), key("Align Right", "text.alignright", "alignRight:", "}")]),
                    menu(.writingDirection, "Writing Direction", nil, [command("Default", nil, "makeTextWritingDirectionNatural:"), command("Right to Left", nil, "makeTextWritingDirectionRightToLeft:"), command("Left to Right", nil, "makeTextWritingDirectionLeftToRight:")]),
                ]),
            ]),
            menu(.view, "View", nil, [app(.toolbar, [command("Customize Toolbar…", nil, "runToolbarCustomizationPalette:")]), app(.sidebar, [key("Show Sidebar", nil, "toggleSidebar:", "s", [.command, .control])]), app(.fullscreen)]),
            menu(.window, "Window", nil, [app(.minimizeAndZoom), app(.bringAllToFront)]),
            menu(.help, "Help", nil, [key("", nil, "showHelp:", "?")]),
        ]
    }
}
