import CoreGraphics
import CoreText
@_spi(Modules) import Foundation

// The system's screen for a font: the families there are, each in its own letters, and their faces if an app wants them.

@MainActor @preconcurrency public protocol UIFontPickerViewControllerDelegate: NSObjectProtocol {
    func fontPickerViewControllerDidPickFont(_ v: UIFontPickerViewController)
    func fontPickerViewControllerDidCancel(_ v: UIFontPickerViewController)
}
extension UIFontPickerViewControllerDelegate {
    public func fontPickerViewControllerDidPickFont(_ v: UIFontPickerViewController) {}
    public func fontPickerViewControllerDidCancel(_ v: UIFontPickerViewController) {}
}

@MainActor @preconcurrency open class UIFontPickerViewController: UIViewController {
    @MainActor @preconcurrency open class Configuration: NSObject, NSCopying {
        open var includeFaces = false, displayUsingSystemFont = false, filteredTraits: UIFontDescriptor.SymbolicTraits = []
        // Which languages a font has letters for isn't known here.
        open var filteredLanguagesPredicate: NSPredicate? { didSet { if filteredLanguagesPredicate != nil { unready("fonts by the languages that they have letters for") as Void } } }
        open var languageFilter: Predicate<[String]>? { didSet { if languageFilter != nil { unready("fonts by the languages that they have letters for") as Void } } }
        public override init() { super.init() }
        public func copy(with zone: NSZone? = nil) -> Any { let c = Configuration(); (c.includeFaces, c.displayUsingSystemFont, c.filteredTraits, c.filteredLanguagesPredicate) = (includeFaces, displayUsingSystemFont, filteredTraits, filteredLanguagesPredicate); return c }
        open class func filterPredicate(forFilteredLanguages l: [String]) -> NSPredicate? { NSPredicate { all, _ in (all as? [String]).map { Set(l).isSubset(of: $0) } ?? false } }
    }
    open private(set) var configuration: Configuration
    open weak var delegate: (any UIFontPickerViewControllerDelegate)?
    open var selectedFontDescriptor: UIFontDescriptor? { didSet { list.chosen = selectedFontDescriptor; if list.isViewLoaded { list.tableView.reloadData() } } }
    private let list: FontList, pages: UINavigationController
    public init(configuration c: Configuration) { (configuration, list) = (c.copy() as! Configuration, FontList(c)); pages = UINavigationController(rootViewController: list); super.init(nibName: nil, bundle: nil); begins() }
    public convenience init() { self.init(configuration: Configuration()) }
    public required init?(coder: NSCoder) { let c = Configuration(); (configuration, list) = (c, FontList(c)); pages = UINavigationController(rootViewController: list); super.init(coder: coder); begins() }
    private func begins() {
        list.navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in guard let self else { return }; dismiss(animated: true); leftByHand() })
        list.chose = { [weak self] d in guard let self else { return }; selectedFontDescriptor = d; delegate?.fontPickerViewControllerDidPickFont(self); if presentingViewController != nil { dismiss(animated: true) } }
        addChild(pages)
        pages.didMove(toParent: self)
    }
    override func leftByHand() { delegate?.fontPickerViewControllerDidCancel(self) }
    open override func viewDidLoad() { super.viewDidLoad(); view.addSubview(pages.view) }
    open override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); pages.view.frame = view.bounds }
}

/// The families, or the faces of one.
private final class FontList: UITableViewController, UISearchResultsUpdating {
    private let how: UIFontPickerViewController.Configuration, family: String?, all: [(name: String, font: UIFontDescriptor, faces: Int)]
    private var shown: [[Int]] = []
    private static func named(_ n: String) -> UIFontDescriptor { UIFontDescriptor(fontAttributes: [.name: n, .size: CGFloat(17)]) }
    var chosen: UIFontDescriptor?, chose: ((UIFontDescriptor) -> Void)?
    init(_ c: UIFontPickerViewController.Configuration, family: String? = nil) {
        (how, self.family) = (c, family)
        func fits(_ d: UIFontDescriptor) -> Bool { c.filteredTraits.isEmpty || !d.symbolicTraits.isDisjoint(with: c.filteredTraits) }
        if let family {
            all = UIFont.fontNames(forFamilyName: family).map { n in let d = Self.named(n); return ((d.object(forKey: .face) as? String) ?? n, d, 1) }.filter { fits($0.1) }
        } else {
            all = UIFont.familyNames.sorted().compactMap { f in
                let names = UIFont.fontNames(forFamilyName: f).filter { fits(Self.named($0)) }
                guard let first = names.first(where: { $0.hasSuffix("-Regular") || !$0.contains("-") }) ?? names.first else { return nil }
                return (f, Self.named(first), names.count)
            }
        }
        super.init(style: .insetGrouped)
        title = family ?? String(system: "Choose Font")
        shown = parted(Array(all.indices))
    }
    required init?(coder: NSCoder) { nil }
    override func viewDidLoad() {
        super.viewDidLoad()
                guard family == nil else { return }
        let s = UISearchController(searchResultsController: nil)
        s.searchResultsUpdater = self
        s.obscuresBackgroundDuringPresentation = false
        // The screen of Apple's is the system's own, whose fields can be spoken to; on a simulator nobody listens.
        s.searchBar.showsBookmarkButton = true
        s.searchBar.setImage(UIImage(systemName: "mic"), for: .bookmark, state: .normal)
        navigationItem.searchController = s
        (navigationItem.hidesSearchBarWhenScrolling, navigationItem.preferredSearchBarPlacement) = (false, .stacked)
    }
    /// Those of one letter are together; the faces of a family are all.
    private func parted(_ l: [Int]) -> [[Int]] {
        guard family == nil else { return [l] }
        var out: [[Int]] = []
        for i in l { if let n = out.last?.last, all[n].name.prefix(1).uppercased() == all[i].name.prefix(1).uppercased() { out[out.count - 1].append(i) } else { out.append([i]) } }
        return out
    }
    private func at(_ i: IndexPath) -> (name: String, font: UIFontDescriptor, faces: Int) { all[shown[i.section][i.row]] }
    private func hasMore(_ one: (name: String, font: UIFontDescriptor, faces: Int)) -> Bool { how.includeFaces && family == nil && one.faces > 1 }
    func updateSearchResults(for s: UISearchController) {
        let t = s.searchBar.text ?? ""
        shown = parted(all.indices.filter { t.isEmpty || all[$0].name.localizedCaseInsensitiveContains(t) })
        tableView.reloadData()
    }
    override func numberOfSections(in t: UITableView) -> Int { shown.count }
    override func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { shown[s].count }
    override func tableView(_ t: UITableView, titleForHeaderInSection s: Int) -> String? { family == nil ? shown[s].first.map { all[$0].name.prefix(1).uppercased() } : nil }
    override func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell {
        let c = t.dequeueReusableCell(withIdentifier: "font") ?? UITableViewCell(style: .default, reuseIdentifier: "font"), one = at(i)
        c.textLabel?.text = one.name
        c.textLabel?.font = how.displayUsingSystemFont ? .systemFont(ofSize: 17) : UIFont(descriptor: one.font, size: 17)
        c.accessoryType = hasMore(one) ? .disclosureIndicator : isChosen(one.font) ? .checkmark : .none
        return c
    }
    private func isChosen(_ d: UIFontDescriptor) -> Bool { guard let chosen else { return false }; return family == nil ? chosen.object(forKey: .family) as? String == d.object(forKey: .family) as? String : chosen.postscriptName == d.postscriptName }
    override func tableView(_ t: UITableView, didSelectRowAt i: IndexPath) {
        let one = at(i)
        t.deselectRow(at: i, animated: true)
        guard hasMore(one) else { chose?(one.font); return }
        let next = FontList(how, family: one.name)
        (next.chosen, next.chose) = (chosen, chose)
        navigationController?.pushViewController(next, animated: true)
    }
}
