@_spi(Modules) import Foundation
@_exported import Contacts
import SwiftUI
@_exported import UIKit

// The system's screens for people: one to choose somebody, one to look at somebody. They do for the app what Apple's do; their looks are
// ours. Who chooses needs no permission: the app sees only whom it was given.

public let CNContactPhoneNumberKeys = [CNContactPhoneNumbersKey]
@objc public final class CNContactProperty: NSObject, @unchecked Sendable { public let contact: CNContact, key: String, value: Any?, identifier: String?, label: String?; init(_ c: CNContact, _ k: String, _ v: Any?, _ i: String?, _ l: String?) { (contact, key, value, identifier, label) = (c, k, v, i, l) } }
@objc @MainActor public protocol CNContactPickerDelegate: NSObjectProtocol {
    @objc optional func contactPickerDidCancel(_ p: CNContactPickerViewController)
    @objc optional func contactPicker(_ p: CNContactPickerViewController, didSelect contact: CNContact)
    @objc optional func contactPicker(_ p: CNContactPickerViewController, didSelect property: CNContactProperty)
    @objc optional func contactPicker(_ p: CNContactPickerViewController, didSelect contacts: [CNContact])
    @objc optional func contactPicker(_ p: CNContactPickerViewController, didSelectContactProperties: [CNContactProperty])
}
private struct Row: Identifiable { let contact: CNContact, name: String; var id: String { contact.identifier }; var letter: String { let c = contact.familyName.first ?? name.first ?? "#"; return c.isLetter ? c.uppercased() : "#" } }
private struct People: View {
    let all: [Row], may: (CNContact) -> Bool, many: Bool, cancel: () -> Void, done: ([CNContact]) -> Void
    @State private var text = ""
    @State private var chosen: Set<String> = []
    private var found: [Row] { text.isEmpty ? all : all.filter { $0.name.localizedCaseInsensitiveContains(text) } }
    var body: some View {
        NavigationStack {
            List {
                let found = found
                ForEach(Set(found.map(\.letter)).sorted(), id: \.self) { l in
                    Section(l) { ForEach(found.filter { $0.letter == l }) { r in Button { if many { if chosen.remove(r.id) == nil { chosen.insert(r.id) } } else { done([r.contact]) } } label: { HStack { if many { Image(systemName: chosen.contains(r.id) ? "checkmark.circle.fill" : "circle").foregroundStyle(chosen.contains(r.id) ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary)) }; Text(r.name).foregroundStyle(Color.primary) } }.disabled(!may(r.contact)) } }
                }
            }.listStyle(.plain).overlay { if all.isEmpty { ContentUnavailableView(String(system: "No Contacts"), systemImage: "person.crop.circle") } }
            .searchable(text: $text).navigationTitle(String(system: "Contacts")).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(String(system: "Cancel"), action: cancel) }; if many { ToolbarItem(placement: .confirmationAction) { Button(String(system: "Done")) { done(all.filter { chosen.contains($0.id) }.map(\.contact)) } } } }
        }
    }
}
@MainActor @preconcurrency open class CNContactPickerViewController: UIViewController {
    open var displayedPropertyKeys: [String]?, predicateForEnablingContact: NSPredicate?, predicateForSelectionOfContact: NSPredicate?, predicateForSelectionOfProperty: NSPredicate?
    open weak var delegate: (any CNContactPickerDelegate)?
    open override func viewDidLoad() {
        super.viewDidLoad()
        let all = _everybody().map { Row(contact: $0, name: CNContactFormatter.string(from: $0, style: .fullName) ?? String(system: "No Name")) }.sorted { ($0.contact.familyName + $0.name).localizedStandardCompare($1.contact.familyName + $1.name) == .orderedAscending }
        let enabled = predicateForEnablingContact
        // Of several ways to say what was chosen, the one that the app listens to.
        let several: ((CNContactPickerViewController, [CNContact]) -> Void)? = delegate?.contactPicker(_:didSelect:), many = several != nil
        let c = UIHostingController(rootView: People(all: all, may: { enabled?.evaluate(with: $0) != false }, many: many, cancel: { [weak self] in guard let self else { return }; self.delegate?.contactPickerDidCancel?(self); self.dismiss(animated: true) }, done: { [weak self] c in
            guard let self else { return }
            if let several { several(self, c) } else if let one = c.first { self.delegate?.contactPicker?(self, didSelect: one) }
            self.dismiss(animated: true)
        }))
        addChild(c); c.view.frame = view.bounds; c.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]; view.addSubview(c.view); c.didMove(toParent: self)
    }
}
@objc @MainActor public protocol CNContactViewControllerDelegate: NSObjectProtocol { @objc optional func contactViewController(_ c: CNContactViewController, shouldPerformDefaultActionFor: CNContactProperty) -> Bool; @objc optional func contactViewController(_ c: CNContactViewController, didCompleteWith: CNContact?) }
private struct Card: View {
    let c: CNContact
    private func rows<V: NSObject>(_ all: [CNLabeledValue<V>], _ f: @escaping (V) -> String) -> some View { ForEach(all, id: \.identifier) { v in VStack(alignment: .leading) { Text(CNLabeledValue<NSString>.localizedString(forLabel: v.label ?? "")).font(.subheadline); Text(f(v.value)).foregroundStyle(.tint) } } }
    var body: some View {
        List {
            Section { VStack { Image(systemName: "person.crop.circle.fill").font(.system(size: 90)).foregroundStyle(.gray); Text(CNContactFormatter.string(from: c, style: .fullName) ?? String(system: "No Name")).font(.title) }.frame(maxWidth: .infinity) }.listRowBackground(Color.clear)
            if c.isKeyAvailable(CNContactPhoneNumbersKey), !c.phoneNumbers.isEmpty { Section { rows(c.phoneNumbers) { $0.stringValue } } }
            if c.isKeyAvailable(CNContactEmailAddressesKey), !c.emailAddresses.isEmpty { Section { rows(c.emailAddresses) { String($0) } } }
            if c.isKeyAvailable(CNContactPostalAddressesKey), !c.postalAddresses.isEmpty { Section { rows(c.postalAddresses) { CNPostalAddressFormatter.string(from: $0, style: .mailingAddress) } } }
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
    public let contact: CNContact
    open var displayedPropertyKeys: [Any]?, allowsEditing = true, allowsActions = true, contactStore: CNContactStore?, parentGroup: CNGroup?, parentContainer: CNContainer?, alternateName: String?, message: String?, shouldShowLinkedContacts = false
    open weak var delegate: (any CNContactViewControllerDelegate)?
    private init(_ c: CNContact, _ k: Int) { (contact, kind) = (c, k); super.init(nibName: nil, bundle: nil) }
    public convenience init(for c: CNContact) { self.init(c, 0) }
    public convenience init(forUnknownContact c: CNContact) { self.init(c, 1) }
    public convenience init(forNewContact c: CNContact?) { self.init(c ?? CNContact(), 2) }
    public required init?(coder: NSCoder) { unready("a contact's screen out of a nib") }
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
        } else { c = UIHostingController(rootView: Card(c: contact)) }
        addChild(c); c.view.frame = view.bounds; c.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]; view.addSubview(c.view); c.didMove(toParent: self)
    }
}
