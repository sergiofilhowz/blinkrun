@_spi(Modules) import Foundation
@_spi(Modules) import UIKit
import PhotosUI
import UniformTypeIdentifiers

// What a page lets somebody choose in something of the phone's: the options of a select in a menu, a day or a time in a picker that hangs on its field,
// files from where the phone has them. `choices.kova` has the page's side.

@MainActor @preconcurrency public final class WKOpenPanelParameters: NSObject {
    public let allowsMultipleSelection: Bool, allowsDirectories: Bool
    init(_ several: Bool, _ folders: Bool) { (allowsMultipleSelection, allowsDirectories) = (several, folders) }
}

/// One thing that a page asks for, until it is closed
@MainActor final class Choice: NSObject {
    private unowned let web: WKWebView
    private let frame: UInt32, node: UInt32, rect: CGRect, isOfSeveral: Bool
    private var isOver = false
    /// It is there as long as it is on the screen.
    private static var now: Choice?

    static func begins(_ r: inout Reader, in web: WKWebView) {
        let c = Choice(&r, web)
        now = c
        switch r.byte() {
        case 0: c.options((0 ..< r.word()).map { _ in Option(marks: r.byte(), group: r.text(), name: r.text()) })
        case 1: c.moment(r.text(), r.text(), least: r.text(), most: r.text(), step: r.text())
        case 2: unready("the picker of a colour for a web page") as Void; c.ends()
        default: c.files(accept: r.text(), folders: r.flag())
        }
    }
    private init(_ r: inout Reader, _ w: WKWebView) {
        web = w
        (frame, node, rect, isOfSeveral) = (r.word(), r.word(), r.rect(), r.flag())
    }
    private func says(_ kind: UInt8, _ more: (inout Note) -> Void = { _ in }) { web.tells(.chooses) { n in n.word(frame); n.word(node); n.byte(kind); more(&n) } }
    private func ends() {
        guard !isOver else { return }
        isOver = true
        says(0)
        if Self.now === self { Self.now = nil }
    }
    private var window: UIViewController? { sequence(first: web as UIResponder, next: \.next).first { $0 is UIViewController } as? UIViewController }
    private func shows(_ c: UIViewController) {
        guard let from = window else { return ends() }
        from.present(c, animated: true)
    }

    /// A menu is gone before what was chosen in it happens, and the page hears of its end last.
    private func opens(_ rows: [UIMenuElement], _ ends: @escaping () -> Bool) {
        Menus.open(UIMenu(children: rows), at: rect, of: web.content, by: self) { DispatchQueue.main.async { [self] in if ends() { self.ends() } } }
    }

    // MARK: Options

    private struct Option { let marks: UInt8, group: String, name: String }
    private func options(_ all: [Option]) {
        var rows: [UIMenuElement] = [], group: [UIMenuElement] = [], name = ""
        func closes() { if !group.isEmpty { rows.append(UIMenu(title: name, options: .displayInline, children: group)) }; group = [] }
        for (i, o) in all.enumerated() {
            var how: UIMenuElement.Attributes = o.marks & 1 != 0 ? .disabled : []
            if isOfSeveral { how.insert(.keepsMenuPresented) }
            let row = UIAction(title: o.name, attributes: how, state: o.marks & 2 != 0 ? .on : .off) { [weak self] a in
                guard let self else { return }
                if self.isOfSeveral { a.state = a.state == .on ? .off : .on }
                self.says(1) { $0.word(UInt32(i)) }
            }
            if o.group != name { closes(); name = o.group }
            if name.isEmpty { rows.append(row) } else { group.append(row) }
        }
        closes()
        guard !rows.isEmpty else { return ends() }
        opens(rows) { true }
    }

    // MARK: Days and times

    private static let forms = ["date": "yyyy-MM-dd", "time": "HH:mm", "datetime-local": "yyyy-MM-dd'T'HH:mm", "month": "yyyy-MM"]
    private func moment(_ kind: String, _ value: String, least: String, most: String, step: String) {
        guard let form = Self.forms[kind] else { unready("the picker of a web page for `\(kind)`") as Void; return ends() }
        let words = DateFormatter(), picker = UIDatePicker()
        words.locale = Locale(identifier: "en_US_POSIX")
        words.calendar = Calendar(identifier: .gregorian)
        words.dateFormat = form
        // What is finer than a minute isn't chosen.
        func date(_ s: String) -> Date? { words.date(from: String(s.prefix(form.filter { $0 != "'" }.count))) }
        picker.datePickerMode = kind == "date" ? .date : kind == "time" ? .time : kind == "month" ? .yearAndMonth : .dateAndTime
        picker.preferredDatePickerStyle = kind == "time" || kind == "month" ? .wheels : .inline
        picker.minimumDate = date(least)
        picker.maximumDate = date(most)
        let given = date(value)
        picker.date = given ?? Date()
        let tells = { [weak self, weak picker] in if let self, let picker { self.says(2) { $0.text(words.string(from: picker.date)) } } }
        picker.addAction(UIAction { _ in tells() }, for: .valueChanged)
        // A field without a day has today's from here on.
        if given == nil { tells() }
        let c = MomentController(picker) { [weak self] in self?.says(2) { $0.text(value) } } gone: { [weak self] in self?.ends() }
        c.modalPresentationStyle = .popover
        c.popoverPresentationController?.sourceView = web.content
        c.popoverPresentationController?.sourceRect = rect
        c.popoverPresentationController?.delegate = c
        shows(c)
    }

    // MARK: Files

    private func files(accept: String, folders: Bool) {
        guard let d = web.uiDelegate else { return offers(accept, folders) }
        let p = WKOpenPanelParameters(isOfSeveral, folders), owed = Owed<[URL]?>("webView:runOpenPanelWithParameters:initiatedByFrame:completionHandler:", d) { [self] in if !isOurs { takes($0) } }
        unasked = { [weak self] in self?.isOurs = true; self?.offers(accept, folders) }
        d.webView(web, runOpenPanelWith: p, initiatedByFrame: web.frame(frame)) { owed.say($0) }
    }
    /// For an app that has nothing to say to it: the phone's own way
    private var unasked: (() -> Void)?, isOurs = false
    static func goesOn() { let f = now?.unasked; now?.unasked = nil; f?() }

    private func offers(_ accept: String, _ folders: Bool) {
        let types = accept.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
        let kinds: [UTType] = types.compactMap { t in t == "image/*" ? .image : t == "video/*" ? .movie : t == "audio/*" ? .audio : t.hasPrefix(".") ? UTType(filenameExtension: String(t.dropFirst())) : UTType(mimeType: t) }
        let seen = kinds.filter { $0.conforms(to: .image) || $0.conforms(to: .movie) }
        var rows: [UIMenuElement] = []
        var isChosen = false
        func row(_ name: String, _ symbol: String, _ f: @escaping () -> Void) { rows.append(UIAction(title: name, image: UIImage(systemName: symbol)) { _ in isChosen = true; f() }) }
        if kinds.isEmpty || !seen.isEmpty {
            row(String(system: "Photo Library"), "photo.on.rectangle") { [self] in
                var c = PHPickerConfiguration()
                c.selectionLimit = isOfSeveral ? 0 : 1
                let images = seen.contains { $0.conforms(to: .image) }, films = seen.contains { $0.conforms(to: .movie) }
                if images != films { c.filter = images ? .images : .videos }
                let p = PHPickerViewController(configuration: c)
                p.delegate = self
                shows(p)
            }
            row(seen.allSatisfy { $0.conforms(to: .image) } && !seen.isEmpty ? String(system: "Take Photo") : String(system: "Take Photo or Video"), "camera") { [self] in unready("the camera for a web page") as Void; takes(nil) }
        }
        row(isOfSeveral ? String(system: "Choose Files") : String(system: "Choose File"), "folder") { [self] in
            let p = UIDocumentPickerViewController(forOpeningContentTypes: folders ? [.folder] : kinds.isEmpty ? [.item] : kinds)
            p.allowsMultipleSelection = isOfSeveral
            p.delegate = self
            shows(p)
        }
        opens(rows) { [self] in if !isChosen { says(4) }; return !isChosen }
    }
    private func takes(_ all: [URL]?) {
        gives((all ?? []).compactMap { u in (try? Data(contentsOf: u)).map { Given(name: u.lastPathComponent, type: UTType(filenameExtension: u.pathExtension)?.preferredMIMEType ?? "", data: $0, path: u.path) } })
    }
    struct Given { let name: String, type: String, data: Data, path: String }
    private func gives(_ all: [Given]) {
        if all.isEmpty { says(4) } else { says(3) { n in
            n.word(UInt32(all.count))
            for f in all {
                let changed = (try? FileManager.default.attributesOfItem(atPath: f.path))?[.modificationDate] as? Date ?? Date()
                n.text(f.name); n.text(f.type); n.data([UInt8](f.data)); n.real((changed.timeIntervalSince1970 * 1000).rounded()); n.text(f.path)
            }
        } }
        ends()
    }
}
extension Choice: UIDocumentPickerDelegate {
    func documentPicker(_ c: UIDocumentPickerViewController, didPickDocumentsAt all: [URL]) { takes(all) }
    func documentPickerWasCancelled(_ c: UIDocumentPickerViewController) { takes(nil) }
}
extension Choice: PHPickerViewControllerDelegate {
    func picker(_ p: PHPickerViewController, didFinishPicking all: [PHPickerResult]) {
        p.dismiss(animated: true)
        Task {
            var got: [Given] = []
            for r in all {
                let i = r.itemProvider, type = i.registeredContentTypes.first { $0.conforms(to: .image) || $0.conforms(to: .movie) } ?? .jpeg
                let data = await withCheckedContinuation { c in _ = i.loadDataRepresentation(for: type) { d, _ in c.resume(returning: d) } }
                if let data { got.append(Given(name: (i.suggestedName ?? "image") + "." + (type.preferredFilenameExtension ?? "jpeg"), type: type.preferredMIMEType ?? "", data: data, path: "")) }
            }
            gives(got)
        }
    }
}

/// A picker with what sets it back, and what closes it
private final class MomentController: UIViewController, UIPopoverPresentationControllerDelegate {
    private let picker: UIDatePicker, resets: () -> Void, gone: () -> Void
    init(_ p: UIDatePicker, _ r: @escaping () -> Void, gone g: @escaping () -> Void) { (picker, resets, gone) = (p, r, g); super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { unready() }
    override func viewDidLoad() {
        super.viewDidLoad()
        let back = UIButton(configuration: .plain(), primaryAction: UIAction(title: String(system: "Reset")) { [unowned self] _ in resets(); dismiss(animated: true) })
        let done = UIButton(configuration: .plain(), primaryAction: UIAction(title: String(system: "Done")) { [unowned self] _ in dismiss(animated: true) })
        let row = UIStackView(arrangedSubviews: [back, UIView(), done]), all = UIStackView(arrangedSubviews: [picker, row])
        all.axis = .vertical
        all.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(all)
        NSLayoutConstraint.activate([all.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16), all.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16), all.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8), all.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -8)])
        preferredContentSize = all.systemLayoutSizeFitting(CGSize(width: 320, height: 0), withHorizontalFittingPriority: .defaultLow, verticalFittingPriority: .fittingSizeLevel)
        preferredContentSize.width = 352
        preferredContentSize.height += 16
    }
    override func viewDidDisappear(_ animated: Bool) { super.viewDidDisappear(animated); gone() }
    func adaptivePresentationStyle(for c: UIPresentationController, traitCollection: UITraitCollection) -> UIModalPresentationStyle { .none }
}
