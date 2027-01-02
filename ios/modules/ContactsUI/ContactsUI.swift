@_spi(Modules) import Foundation
@_exported import Contacts
import SwiftUI
@_exported import UIKit

// The system's screens for people: one to choose somebody, one to look at somebody. They do for the app what Apple's do; their looks are
// ours. Who chooses needs no permission: the app sees only whom it was given.

public let CNContactPhoneNumberKeys = [CNContactPhoneNumbersKey]
@objc public final class CNContactProperty: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public func copy(with: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(contact, forKey: "contact"); for (k, v) in [("key", key), ("identifier", identifier), ("label", label)] { c.encode(v, forKey: k) }; c.encode(value, forKey: "value") }
    public convenience init?(coder c: NSCoder) {
        func s(_ k: String) -> String? { c.decodeObject(of: NSString.self, forKey: k) as String? }
        guard let p = c.decodeObject(of: CNContact.self, forKey: "contact"), let k = s("key") else { return nil }
        self.init(p, k, c.decodeObject(of: [NSString.self, CNPhoneNumber.self, CNPostalAddress.self, CNContactRelation.self, CNSocialProfile.self, CNInstantMessageAddress.self, NSDateComponents.self], forKey: "value"), s("identifier"), s("label"))
    }
    public let contact: CNContact, key: String, value: Any?, identifier: String?, label: String?; init(_ c: CNContact, _ k: String, _ v: Any?, _ i: String?, _ l: String?) { (contact, key, value, identifier, label) = (c, k, v, i, l) } }
@objc @MainActor public protocol CNContactPickerDelegate: NSObjectProtocol {
    @objc optional func contactPickerDidCancel(_ p: CNContactPickerViewController)
    @objc optional func contactPicker(_ p: CNContactPickerViewController, didSelect contact: CNContact)
    @objc optional func contactPicker(_ p: CNContactPickerViewController, didSelect property: CNContactProperty)
    @objc optional func contactPicker(_ p: CNContactPickerViewController, didSelect contacts: [CNContact])
    @objc optional func contactPicker(_ p: CNContactPickerViewController, didSelectContactProperties: [CNContactProperty])
}
private struct Row: Identifiable { let contact: CNContact, name: String; var id: String { contact.identifier }; var letter: String { let c = contact.familyName.first ?? name.first ?? "#"; return c.isLetter ? c.uppercased() : "#" } }
/// What a tap on somebody does, by what the app listens to.
private struct Ways {
    var may: (CNContact) -> Bool = { _ in true }, picks: (CNContact) -> Bool = { _ in true }, takes: (CNContactProperty) -> Bool = { _ in true }, keys: Set<String>?
    /// Several people, or several lines of them, are ticked until one is done.
    var many = false, lines = false
    var cancel: () -> Void = {}, people: ([CNContact]) -> Void = { _ in }, told: ([CNContactProperty]) -> Void = { _ in }
}
private struct People: View {
    let all: [Row], ways: Ways
    @State private var text = ""
    @State private var chosen: Set<String> = []
    @State private var ticked: [String: CNContactProperty] = [:]
    private var found: [Row] { text.isEmpty ? all : all.filter { $0.name.localizedCaseInsensitiveContains(text) } }
    private var end: some View { Button(String(system: "Done")) { ways.lines ? ways.told(all.flatMap { r in Card.lines(r.contact, ways.keys).compactMap { ticked[$0.id] } }) : ways.people(all.filter { chosen.contains($0.id) }.map(\.contact)) } }
    @ViewBuilder private func row(_ r: Row) -> some View {
        let words = Text(r.name).foregroundStyle(Color.primary)
        if ways.many {
            Button { if chosen.remove(r.id) == nil { chosen.insert(r.id) } } label: { HStack { Image(systemName: chosen.contains(r.id) ? "checkmark.circle.fill" : "circle").foregroundStyle(chosen.contains(r.id) ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary)); words } }
        } else if !ways.lines, ways.picks(r.contact) {
            Button { ways.people([r.contact]) } label: { words }
        } else {
            NavigationLink {
                Card(c: r.contact, keys: ways.keys, ticked: ways.lines ? Set(ticked.keys) : nil) { id, p in
                    if ways.lines { if ticked.removeValue(forKey: id) == nil { ticked[id] = p } } else if ways.takes(p) { ways.told([p]) } else { Card.does(p) }
                }.toolbar { if ways.lines { ToolbarItem(placement: .confirmationAction) { end } } else { ToolbarItem(placement: .confirmationAction) { Button(String(system: "Cancel"), action: ways.cancel) } } }
            } label: { words }
        }
    }
    var body: some View {
        NavigationStack {
            List {
                let found = found
                ForEach(Set(found.map(\.letter)).sorted(), id: \.self) { l in Section(l) { ForEach(found.filter { $0.letter == l }) { r in row(r).disabled(!ways.may(r.contact)) } } }
            }.listStyle(.plain).overlay { if all.isEmpty { ContentUnavailableView(String(system: "No Contacts"), systemImage: "person.crop.circle") } }
            .searchable(text: $text).navigationTitle(String(system: "Contacts")).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(String(system: "Cancel"), action: ways.cancel) }; if ways.many || ways.lines { ToolbarItem(placement: .confirmationAction) { end } } }
        }
    }
}
@MainActor @preconcurrency open class CNContactPickerViewController: UIViewController {
    open var displayedPropertyKeys: [String]?, predicateForEnablingContact: NSPredicate?, predicateForSelectionOfContact: NSPredicate?, predicateForSelectionOfProperty: NSPredicate?
    open weak var delegate: (any CNContactPickerDelegate)?
    open override func viewDidLoad() {
        super.viewDidLoad()
        let all = _everybody().map { Row(contact: $0, name: CNContactFormatter.string(from: $0, style: .fullName) ?? String(system: "No Name")) }.sorted { ($0.contact.familyName + $0.name).localizedStandardCompare($1.contact.familyName + $1.name) == .orderedAscending }
        // Of several ways to say what was chosen, the one that the app listens to.
        let one: ((CNContactPickerViewController, CNContact) -> Void)? = delegate?.contactPicker(_:didSelect:), several: ((CNContactPickerViewController, [CNContact]) -> Void)? = delegate?.contactPicker(_:didSelect:)
        let line: ((CNContactPickerViewController, CNContactProperty) -> Void)? = delegate?.contactPicker(_:didSelect:), lines: ((CNContactPickerViewController, [CNContactProperty]) -> Void)? = delegate?.contactPicker(_:didSelectContactProperties:)
        let enabled = predicateForEnablingContact, whole = predicateForSelectionOfContact, part = predicateForSelectionOfProperty
        var ways = Ways()
        (ways.many, ways.lines) = (several != nil, several == nil && lines != nil)
        ways.keys = displayedPropertyKeys.map(Set.init)
        ways.may = { enabled?.evaluate(with: $0) != false }
        ways.picks = { c in whole.map { $0.evaluate(with: c) } ?? (one != nil || line == nil) }
        ways.takes = { p in part.map { $0.evaluate(with: p) } ?? true }
        ways.cancel = { [weak self] in guard let self else { return }; self.delegate?.contactPickerDidCancel?(self); self.dismiss(animated: true) }
        ways.people = { [weak self] c in guard let self else { return }; if let several { several(self, c) } else if let first = c.first { one?(self, first) }; self.dismiss(animated: true) }
        ways.told = { [weak self] p in guard let self else { return }; if let lines { lines(self, p) } else if let first = p.first { line?(self, first) }; self.dismiss(animated: true) }
        let c = UIHostingController(rootView: People(all: all, ways: ways))
        addChild(c); c.view.frame = view.bounds; c.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]; view.addSubview(c.view); c.didMove(toParent: self)
    }
}
@objc @MainActor public protocol CNContactViewControllerDelegate: NSObjectProtocol { @objc optional func contactViewController(_ c: CNContactViewController, shouldPerformDefaultActionFor: CNContactProperty) -> Bool; @objc optional func contactViewController(_ c: CNContactViewController, didCompleteWith: CNContact?) }
private struct Card: View {
    struct Line: Identifiable { let id: String, key: String, title: String, text: String, whole: CNContactProperty }
    let c: CNContact, keys: Set<String>?, ticked: Set<String>?
    var name: String?, message: String?
    let taps: (String, CNContactProperty) -> Void
    init(c: CNContact, keys: Set<String>?, ticked: Set<String>? = nil, name: String? = nil, message: String? = nil, taps: @escaping (String, CNContactProperty) -> Void) { (self.c, self.keys, self.ticked, self.name, self.message, self.taps) = (c, keys, ticked, name, message, taps) }
    static func lines(_ c: CNContact, _ keys: Set<String>?) -> [Line] {
        func all<V: NSObject>(_ key: String, _ of: @autoclosure () -> [CNLabeledValue<V>], _ f: (V) -> String) -> [Line] {
            guard keys?.contains(key) != false, c.isKeyAvailable(key) else { return [] }
            return of().map { Line(id: $0.identifier, key: key, title: CNLabeledValue<NSString>.localizedString(forLabel: $0.label ?? ""), text: f($0.value), whole: CNContactProperty(c, key, $0.value, $0.identifier, $0.label)) }
        }
        return all(CNContactPhoneNumbersKey, c.phoneNumbers) { $0.stringValue } + all(CNContactEmailAddressesKey, c.emailAddresses) { String($0) } + all(CNContactUrlAddressesKey, c.urlAddresses) { String($0) }
            + all(CNContactPostalAddressesKey, c.postalAddresses) { CNPostalAddressFormatter.string(from: $0, style: .mailingAddress) }
    }
    /// A number is called, an address is written to.
    static func does(_ p: CNContactProperty) {
        let to: String? = switch p.value { case let n as CNPhoneNumber: "tel:" + n.stringValue.filter { $0.isNumber || $0 == "+" }; case let s as NSString: p.key == CNContactEmailAddressesKey ? "mailto:\(s)" : "\(s)"; default: nil }
        if let u = to.flatMap(URL.init(string:)) { UIApplication.shared.open(u) }
    }
    var body: some View {
        let all = Self.lines(c, keys)
        List {
            Section { VStack { Image(systemName: "person.crop.circle.fill").font(.system(size: 90)).foregroundStyle(.gray); Text(CNContactFormatter.string(from: c, style: .fullName) ?? name ?? String(system: "No Name")).font(.title); if let message { Text(message).foregroundStyle(.secondary) } }.frame(maxWidth: .infinity) }.listRowBackground(Color.clear)
            ForEach([CNContactPhoneNumbersKey, CNContactEmailAddressesKey, CNContactUrlAddressesKey, CNContactPostalAddressesKey], id: \.self) { k in
                let some = all.filter { $0.key == k }
                if !some.isEmpty {
                    Section { ForEach(some) { l in Button { taps(l.id, l.whole) } label: { HStack { VStack(alignment: .leading) { Text(l.title).font(.subheadline).foregroundStyle(Color.primary); Text(l.text).foregroundStyle(.tint) }; if ticked?.contains(l.id) == true { Spacer(); Image(systemName: "checkmark") } } } } }
                }
            }
        }
    }
}
private struct Written: View {
    let old: CNContact, end: (CNContact?) -> Void
    @State private var given: String
    @State private var family: String
    @State private var company: String
    @State private var phone: String
    @State private var mail: String
    init(_ c: CNContact?, _ end: @escaping (CNContact?) -> Void) { let c = c ?? CNContact(); (old, self.end) = (c, end); (_given, _family, _company, _phone, _mail) = (State(initialValue: c.givenName), State(initialValue: c.familyName), State(initialValue: c.organizationName), State(initialValue: c.phoneNumbers.first?.value.stringValue ?? ""), State(initialValue: c.emailAddresses.first.map { String($0.value) } ?? "")) }
    private func save() {
        let c = old.mutableCopy() as! CNMutableContact
        (c.givenName, c.familyName, c.organizationName) = (given, family, company)
        if !phone.isEmpty { c.phoneNumbers = [CNLabeledValue(label: old.phoneNumbers.first?.label ?? CNLabelPhoneNumberMobile, value: CNPhoneNumber(stringValue: phone))] + old.phoneNumbers.dropFirst() }
        if !mail.isEmpty { c.emailAddresses = [CNLabeledValue(label: old.emailAddresses.first?.label ?? CNLabelHome, value: NSString(string: mail))] + old.emailAddresses.dropFirst() }
        end(c)
    }
    var body: some View {
        Form { Section { TextField(String(system: "First name"), text: $given); TextField(String(system: "Last name"), text: $family); TextField(String(system: "Company"), text: $company) }; Section { TextField(String(system: "Phone"), text: $phone).keyboardType(.phonePad) }; Section { TextField(String(system: "Email"), text: $mail).keyboardType(.emailAddress).textInputAutocapitalization(.never) } }
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(String(system: "Cancel")) { end(nil) } }; ToolbarItem(placement: .confirmationAction) { Button(String(system: "Done"), action: save).disabled(given.isEmpty && family.isEmpty && company.isEmpty && phone.isEmpty && mail.isEmpty) } }
    }
}
@MainActor @preconcurrency open class CNContactViewController: UIViewController {
    private let kind: Int
    public private(set) var contact: CNContact
    open var displayedPropertyKeys: [Any]?, allowsEditing = true, allowsActions = true, contactStore: CNContactStore?, parentGroup: CNGroup?, parentContainer: CNContainer?, alternateName: String?, message: String?, shouldShowLinkedContacts = false
    open weak var delegate: (any CNContactViewControllerDelegate)?
    private init(_ c: CNContact, _ k: Int) { (contact, kind) = (c, k); super.init(nibName: nil, bundle: nil) }
    public convenience init(for c: CNContact) { self.init(c, 0) }
    public convenience init(forUnknownContact c: CNContact) { self.init(c, 1) }
    public convenience init(forNewContact c: CNContact?) { self.init(c ?? CNContact(), 2) }
    public required init?(coder: NSCoder) { unready("a contact's screen out of a nib") }
    private func card() -> UIViewController {
        if kind == 0, allowsEditing { navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .edit, primaryAction: UIAction { [weak self] _ in self?.edit() }) }
        let keys = displayedPropertyKeys.map { Set($0.compactMap { $0 as? String }) }
        return UIHostingController(rootView: Card(c: contact, keys: keys, name: alternateName, message: message) { [weak self] _, p in
            guard let self, self.delegate?.contactViewController?(self, shouldPerformDefaultActionFor: p) != false, self.allowsActions else { return }
            Card.does(p)
        })
    }
    private func edit() {
        let n = UINavigationController()
        n.viewControllers = [UIHostingController(rootView: Written(contact) { [weak self, weak n] made in
            n?.dismiss(animated: true)
            guard let self, let made = made as? CNMutableContact else { return }
            let r = CNSaveRequest(); r.update(made)
            do { try (self.contactStore ?? CNContactStore()).execute(r) } catch { _noted("ContactsUI: the contact isn't saved: \(error.localizedDescription)") }
            self.contact = made
            self.show(self.card())
            self.delegate?.contactViewController?(self, didCompleteWith: made)
        })]
        present(n, animated: true)
    }
    private func show(_ c: UIViewController) {
        for old in children { old.willMove(toParent: nil); old.view.removeFromSuperview(); old.removeFromParent() }
        addChild(c); c.view.frame = view.bounds; c.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]; view.addSubview(c.view); c.didMove(toParent: self)
    }
    open class func descriptorForRequiredKeys() -> CNKeyDescriptor { CNContactVCardSerialization.descriptorForRequiredKeys() }
    open override func viewDidLoad() {
        super.viewDidLoad()
        let c: UIViewController
        if kind == 2 {
            title = String(system: "New Contact")
            let w = UIHostingController(rootView: Written(contact) { [weak self] made in
                guard let self else { return }
                if let made = made as? CNMutableContact { let r = CNSaveRequest(); r.add(made, toContainerWithIdentifier: self.parentContainer?.identifier); do { try (self.contactStore ?? CNContactStore()).execute(r) } catch { _noted("ContactsUI: the contact isn't saved: \(error.localizedDescription)") } }
                self.delegate?.contactViewController?(self, didCompleteWith: made)
            })
            c = w
        } else { c = card() }
        show(c)
    }
}
