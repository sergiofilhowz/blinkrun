import SwiftUI
import UIKit

/// Screens of UIKit alone, with what nearly every app of it has: stacks, tables, collections, buttons, tabs, pages, a search.
struct KitScreen: UIViewControllerRepresentable {
    enum Kind: String, CaseIterable { case stacks, buttons, knobs, table, cards, grid, sides, outline, tabs, pages, search }
    let kind: Kind
    @MainActor static let all: [Screens.Screen] = Kind.allCases.map { k in ("kit" + k.rawValue, { AnyView(KitScreen(kind: k).ignoresSafeArea()) }) }
    func updateUIViewController(_ c: UIViewController, context: Context) {}
    func makeUIViewController(context: Context) -> UIViewController {
        switch kind {
        case .stacks: Shown { KitStacks.fill($0) }
        case .buttons: Shown { KitButtons.fill($0) }
        case .knobs: Shown { KitKnobs.fill($0) }
        case .table: UINavigationController(rootViewController: KitTable(style: .plain))
        case .cards: UINavigationController(rootViewController: KitTable(style: .insetGrouped))
        case .grid: UINavigationController(rootViewController: KitGrid(collectionViewLayout: KitGrid.squares))
        case .sides: UINavigationController(rootViewController: KitGrid(collectionViewLayout: KitGrid.aside))
        case .outline: UINavigationController(rootViewController: KitOutline(collectionViewLayout: UICollectionViewCompositionalLayout.list(using: .init(appearance: .insetGrouped))))
        case .tabs: tabs()
        case .pages: KitPages()
        case .search: search()
        }
    }
    private func tabs() -> UIViewController {
        let t = UITabBarController(), all = [("Home", "house"), ("Found", "magnifyingglass"), ("Told", "bell")]
        t.viewControllers = all.enumerated().map { i, one in
            let c = UINavigationController(rootViewController: KitTable(style: i == 0 ? .insetGrouped : .plain))
            c.tabBarItem = UITabBarItem(title: one.0, image: UIImage(systemName: one.1), tag: i)
            return c
        }
        t.viewControllers![2].tabBarItem.badgeValue = "3"
        return t
    }
    private func search() -> UIViewController {
        let c = KitTable(style: .plain), s = UISearchController(searchResultsController: nil), n = UINavigationController(rootViewController: c)
        s.searchBar.placeholder = "Find a row"
        s.searchResultsUpdater = c
        c.navigationItem.searchController = s
        c.navigationItem.preferredSearchBarPlacement = .stacked
        return n
    }
}
private final class Shown: UIViewController {
    private let fill: (UIView) -> Void
    init(_ f: @escaping (UIView) -> Void) { fill = f; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { nil }
    override func viewDidLoad() { super.viewDidLoad(); view.backgroundColor = .systemBackground; fill(view) }
}
@MainActor private func words(_ t: String, _ c: UIColor = .label) -> UILabel { let l = UILabel(); l.text = t; l.textColor = c; return l }
@MainActor private func block(_ c: UIColor, _ w: CGFloat, _ h: CGFloat) -> UIView { let v = UIView(); v.backgroundColor = c; v.layer.cornerRadius = 6; v.widthAnchor.constraint(equalToConstant: w).isActive = true; v.heightAnchor.constraint(equalToConstant: h).isActive = true; return v }
/// One under the other, from the top of the screen on
@MainActor private func column(_ v: UIView, _ gap: CGFloat = 14) -> UIStackView {
    let s = UIStackView()
    (s.axis, s.spacing, s.alignment, s.translatesAutoresizingMaskIntoConstraints) = (.vertical, gap, .leading, false)
    v.addSubview(s)
    NSLayoutConstraint.activate([s.topAnchor.constraint(equalTo: v.safeAreaLayoutGuide.topAnchor, constant: 12), s.leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: 20), s.trailingAnchor.constraint(equalTo: v.trailingAnchor, constant: -20)])
    return s
}

@MainActor private enum KitStacks {
    static func fill(_ v: UIView) {
        let all = column(v)
        for d in [UIStackView.Distribution.fill, .fillEqually, .fillProportionally, .equalSpacing, .equalCentering] {
            let s = UIStackView(arrangedSubviews: [words("One"), words("Number two"), words("3")])
            (s.distribution, s.spacing, s.backgroundColor) = (d, 8, .secondarySystemBackground)
            for one in s.arrangedSubviews { one.backgroundColor = .systemTeal.withAlphaComponent(0.3) }
            all.addArrangedSubview(s)
            s.widthAnchor.constraint(equalTo: all.widthAnchor).isActive = true
        }
        for a in [UIStackView.Alignment.top, .center, .bottom, .fill, .firstBaseline] {
            let large = words("Large"), s = UIStackView(arrangedSubviews: [block(.systemIndigo, 30, 50), large, words("small")])
            large.font = .boldSystemFont(ofSize: 30)
            (s.alignment, s.spacing, s.backgroundColor, s.isLayoutMarginsRelativeArrangement) = (a, 10, .secondarySystemBackground, true)
            s.layoutMargins = UIEdgeInsets(top: 6, left: 12, bottom: 6, right: 12)
            all.addArrangedSubview(s)
        }
    }
}
@MainActor private enum KitButtons {
    static func fill(_ v: UIView) {
        let all = column(v, 10), kinds: [UIButton.Configuration] = [.plain(), .gray(), .tinted(), .filled(), .bordered(), .borderedProminent(), .glass(), .prominentGlass()]
        for k in kinds {
            let row = UIStackView()
            row.spacing = 10
            for i in 0..<3 {
                var c = k
                c.title = ["Title", "Off", "On"][i]
                if i == 0 { c.image = UIImage(systemName: "star"); c.imagePadding = 4 }
                let b = UIButton(configuration: c)
                (b.isEnabled, b.isSelected) = (i != 1, i == 2)
                row.addArrangedSubview(b)
            }
            all.addArrangedSubview(row)
        }
        for z in [UIButton.Configuration.Size.mini, .medium, .large] {
            var c = UIButton.Configuration.filled()
            (c.title, c.subtitle, c.image, c.buttonSize, c.imagePadding) = ("Title", "And more", UIImage(systemName: "heart.fill"), z, 8)
            all.addArrangedSubview(UIButton(configuration: c))
        }
        let row = UIStackView()
        row.spacing = 10
        for style in [UIButton.Configuration.CornerStyle.small, .medium, .large, .capsule] { var c = UIButton.Configuration.tinted(); (c.title, c.cornerStyle) = ("Round", style); row.addArrangedSubview(UIButton(configuration: c)) }
        all.addArrangedSubview(row)
        var c = UIButton.Configuration.gray()
        (c.title, c.showsActivityIndicator, c.imagePadding) = ("Busy", true, 6)
        all.addArrangedSubview(UIButton(configuration: c))
    }
}
@MainActor private enum KitKnobs {
    static func fill(_ v: UIView) {
        let all = column(v, 18), one = UISegmentedControl(items: ["Day", "Week", "Month"]), two = UISegmentedControl(items: [UIImage(systemName: "star")!, "Words", UIImage(systemName: "bell")!]), step = UIStepper(), far = UIProgressView(progressViewStyle: .default), dots = UIPageControl(), many = UIPageControl(), well = UIColorWell()
        (one.selectedSegmentIndex, two.selectedSegmentIndex, far.progress) = (1, 0, 0.4)
        (dots.numberOfPages, dots.currentPage, dots.backgroundStyle, many.numberOfPages, many.currentPage) = (4, 1, .prominent, 30, 12)
        for p in [dots, many] { p.pageIndicatorTintColor = .tertiaryLabel; p.currentPageIndicatorTintColor = .label }
        well.selectedColor = .systemPink
        for k in [one, two, step, far, dots, many, well] as [UIView] { all.addArrangedSubview(k) }
        for k in [one, far] as [UIView] { k.widthAnchor.constraint(equalTo: all.widthAnchor).isActive = true }
        let plain = UISearchBar(), busy = UISearchBar()
        plain.placeholder = "Find it"
        (busy.text, busy.showsCancelButton, busy.scopeButtonTitles, busy.showsScopeBar) = ("Words", true, ["All", "Some"], true)
        for b in [plain, busy] { all.addArrangedSubview(b); b.widthAnchor.constraint(equalTo: all.widthAnchor).isActive = true }
    }
}
/// Rows of each look, in three sections
private final class KitTable: UITableViewController, UISearchResultsUpdating {
    private let all = [["Alpha", "Beta", "Gamma", "Delta"], ["Epsilon", "Zeta"], (1...24).map { "Row \($0)" }]
    private var rows: [[String]] = []
    override func viewDidLoad() {
        super.viewDidLoad()
        (title, rows) = ("Things", all)
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "row")
        navigationItem.rightBarButtonItem = editButtonItem
        navigationController?.navigationBar.prefersLargeTitles = true
    }
    func updateSearchResults(for s: UISearchController) { let t = s.searchBar.text ?? ""; rows = t.isEmpty ? all : all.map { $0.filter { $0.localizedCaseInsensitiveContains(t) } }; tableView.reloadData() }
    override func numberOfSections(in t: UITableView) -> Int { rows.count }
    override func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { rows[s].count }
    override func tableView(_ t: UITableView, titleForHeaderInSection s: Int) -> String? { ["Letters", "More letters", "Numbers"][s] }
    override func tableView(_ t: UITableView, titleForFooterInSection s: Int) -> String? { s == 1 ? "What is said under a section." : nil }
    override func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell {
        let one = t.dequeueReusableCell(withIdentifier: "row", for: i)
        var c = one.defaultContentConfiguration()
        c.text = rows[i.section][i.row]
        if i.section < 2 { c.image = UIImage(systemName: "star") }
        if i.section == 0 { c.secondaryText = "In the first section" }
        one.contentConfiguration = c
        one.accessoryType = [.disclosureIndicator, .checkmark, .none][i.section]
        return one
    }
    override func tableView(_ t: UITableView, trailingSwipeActionsConfigurationForRowAt i: IndexPath) -> UISwipeActionsConfiguration? {
        UISwipeActionsConfiguration(actions: [UIContextualAction(style: .destructive, title: "Delete") { _, _, done in done(false) }, UIContextualAction(style: .normal, title: "Flag") { _, _, done in done(true) }])
    }
}
private final class KitGrid: UICollectionViewController {
    private static func item(_ w: NSCollectionLayoutDimension, _ h: NSCollectionLayoutDimension) -> NSCollectionLayoutSize { NSCollectionLayoutSize(widthDimension: w, heightDimension: h) }
    static var squares: UICollectionViewLayout {
        let one = NSCollectionLayoutItem(layoutSize: item(.fractionalWidth(1 / 3), .fractionalHeight(1)))
        one.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 4)
        let s = NSCollectionLayoutSection(group: .horizontal(layoutSize: item(.fractionalWidth(1), .fractionalWidth(1 / 3)), subitems: [one]))
        s.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12)
        return UICollectionViewCompositionalLayout(section: s)
    }
    /// Each section goes aside by itself.
    static var aside: UICollectionViewLayout {
        UICollectionViewCompositionalLayout { i, _ in
            let s = NSCollectionLayoutSection(group: .horizontal(layoutSize: item(.fractionalWidth(i == 0 ? 0.9 : 0.4), .absolute(i == 0 ? 200 : 110)), subitems: [NSCollectionLayoutItem(layoutSize: item(.fractionalWidth(1), .fractionalHeight(1)))]))
            (s.orthogonalScrollingBehavior, s.interGroupSpacing) = (i == 0 ? .groupPagingCentered : .continuous, 10)
            s.contentInsets = NSDirectionalEdgeInsets(top: 10, leading: 20, bottom: 10, trailing: 20)
            return s
        }
    }
    private let colours: [UIColor] = [.systemRed, .systemOrange, .systemYellow, .systemGreen, .systemTeal, .systemBlue, .systemIndigo, .systemPurple]
    private lazy var square = UICollectionView.CellRegistration<UICollectionViewCell, Int> { [colours] c, i, n in
        var g = UIBackgroundConfiguration.clear()
        (g.backgroundColor, g.cornerRadius) = (colours[(n + i.section * 3) % colours.count], 14)
        c.backgroundConfiguration = g
        var t = UIListContentConfiguration.cell()
        (t.text, t.textProperties.color, t.textProperties.alignment) = ("\(n + 1)", .white, .center)
        c.contentConfiguration = t
    }
    override func viewDidLoad() { super.viewDidLoad(); title = "Colours"; _ = square }
    override func numberOfSections(in c: UICollectionView) -> Int { 4 }
    override func collectionView(_ c: UICollectionView, numberOfItemsInSection s: Int) -> Int { 9 }
    override func collectionView(_ c: UICollectionView, cellForItemAt i: IndexPath) -> UICollectionViewCell { c.dequeueConfiguredReusableCell(using: square, for: i, item: i.item) }
}
/// Rows within rows, which open
private final class KitOutline: UICollectionViewController {
    private var source: UICollectionViewDiffableDataSource<Int, String>!
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Outline"
        let row = UICollectionView.CellRegistration<UICollectionViewListCell, String> { c, _, t in
            var g = c.defaultContentConfiguration()
            (g.text, g.image) = (t, UIImage(systemName: t.contains(" ") ? "doc" : "folder"))
            c.contentConfiguration = g
            c.accessories = t.contains(" ") ? [.disclosureIndicator()] : [.outlineDisclosure()]
        }
        source = UICollectionViewDiffableDataSource(collectionView: collectionView) { c, i, t in c.dequeueConfiguredReusableCell(using: row, for: i, item: t) }
        var all = NSDiffableDataSourceSectionSnapshot<String>()
        for top in ["Papers", "Pictures", "Sounds"] { all.append([top]); all.append((1...3).map { "\(top) \($0)" }, to: top) }
        all.expand(["Pictures"])
        source.apply(all, to: 0, animatingDifferences: false)
    }
}
private final class KitPages: UIPageViewController, UIPageViewControllerDataSource {
    private let all: [UIViewController] = [UIColor.systemTeal, .systemPink, .systemIndigo, .systemOrange].enumerated().map { i, c in
        Shown { v in let l = words("Page \(i + 1)", .white); l.font = .boldSystemFont(ofSize: 40); l.sizeToFit(); l.center = CGPoint(x: 201, y: 380); v.backgroundColor = c; v.addSubview(l) }
    }
    init() { super.init(transitionStyle: .scroll, navigationOrientation: .horizontal) }
    required init?(coder: NSCoder) { super.init(coder: coder) }
    override func viewDidLoad() { super.viewDidLoad(); view.backgroundColor = .black; dataSource = self; setViewControllers([all[1]], direction: .forward, animated: false) }
    private func by(_ c: UIViewController, _ d: Int) -> UIViewController? { let i = all.firstIndex(of: c)! + d; return all.indices.contains(i) ? all[i] : nil }
    func pageViewController(_ p: UIPageViewController, viewControllerBefore c: UIViewController) -> UIViewController? { by(c, -1) }
    func pageViewController(_ p: UIPageViewController, viewControllerAfter c: UIViewController) -> UIViewController? { by(c, 1) }
    func presentationCount(for p: UIPageViewController) -> Int { all.count }
    func presentationIndex(for p: UIPageViewController) -> Int { 1 }
}
