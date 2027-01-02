import CoreGraphics

// What a file of Interface Builder says of tables and collections, and of what is in them.

/// A section of a table whose rows are all in the file
@MainActor final class BoardSection {
    let title: String?, under: String?, cells: [UITableViewCell], highs: [CGFloat?]
    init(_ t: String?, _ u: String?, _ all: [(UITableViewCell, CGFloat?)]) { (title, under, cells, highs) = (t, u, all.map(\.0), all.map(\.1)) }
}

extension BoardCoder {
    var tableStyle: UITableView.Style { pick(at["style"], ["plain", "grouped", "insetGrouped"]).flatMap { UITableView.Style(rawValue: $0) } ?? .plain }
    func read(_ t: UITableView) {
        let n = at
        if let h = n.number("rowHeight") { t.rowHeight = h }
        if let c = n.whole("sectionIndexMinimumDisplayRowCount") { t.sectionIndexMinimumDisplayRowCount = c }
        if let h = n.number("estimatedRowHeight") { t.estimatedRowHeight = h }
        // What Interface Builder writes into every table with groups is no wish: words there take the room that they need.
        if let h = n.number("sectionHeaderHeight"), t.style == .plain || h != 18 { t.sectionHeaderHeight = h }
        if let h = n.number("sectionFooterHeight"), t.style == .plain || h != 18 { t.sectionFooterHeight = h }
        if let h = n.number("estimatedSectionHeaderHeight") { t.estimatedSectionHeaderHeight = h }
        if let h = n.number("estimatedSectionFooterHeight") { t.estimatedSectionFooterHeight = h }
        if let s = n["separatorStyle"] { t.separatorStyle = s == "none" ? .none : .singleLine }
        if let i = n.kid("separatorInset") { t.separatorInset = insets(i) }
        if let c = color(n, "separatorColor") { t.separatorColor = c }
        if let b = n.bool("allowsSelection") { t.allowsSelection = b }
        if let b = n.bool("allowsMultipleSelection") { t.allowsMultipleSelection = b }
        if let b = n.bool("allowsSelectionDuringEditing") { t.allowsSelectionDuringEditing = b }
        if let b = n.bool("allowsMultipleSelectionDuringEditing") { t.allowsMultipleSelectionDuringEditing = b }
        if let v = n.kid("backgroundView"), let o = object(v) as? UIView { t.backgroundView = o }
        if let v = n.kid("tableHeaderView"), let o = object(v) as? UIView { t.tableHeaderView = o }
        if let v = n.kid("tableFooterView"), let o = object(v) as? UIView { t.tableFooterView = o }
        for c in n.all("prototypes") { if let id = c["reuseIdentifier"] { t.register(UINib(c, seat), forCellReuseIdentifier: id) } }
        let all = n.all("sections").map { s in
            BoardSection(file.words(s["headerTitle"], s.id, "headerTitle"), file.words(s["footerTitle"], s.id, "footerTitle"), s.all("cells").compactMap { c in (object(c) as? UITableViewCell).map { ($0, c.number("rowHeight")) } })
        }
        if !all.isEmpty { t.still = all }
    }
    private static let marks = ["none", "disclosureIndicator", "detailDisclosureButton", "checkmark", "detailButton"]
    var cellStyle: UITableViewCell.CellStyle { pick(at["style"], ["IBUITableViewCellStyleDefault", "IBUITableViewCellStyleValue1", "IBUITableViewCellStyleValue2", "IBUITableViewCellStyleSubtitle"]).flatMap { UITableViewCell.CellStyle(rawValue: $0) } ?? .default }
    func read(_ c: UITableViewCell) {
        // How high a prototype is there is only for who draws it.
        _ = at["rowHeight"]
        let n = at
        if let b = n.kid("contentView") {
            within(b, c.contentView) { read(c.contentView) }
            c.takes(known[n["textLabel"] ?? ""] as? UILabel, known[n["detailTextLabel"] ?? ""] as? UILabel, known[n["imageView"] ?? ""] as? UIImageView)
        }
        if let s = pick(n["selectionStyle"], ["none", "blue", "gray", "default"]) { c.selectionStyle = UITableViewCell.SelectionStyle(rawValue: s)! }
        if let a = pick(n["accessoryType"], Self.marks) { c.accessoryType = UITableViewCell.AccessoryType(rawValue: a)! }
        if let a = pick(n["editingAccessoryType"], Self.marks) { c.editingAccessoryType = UITableViewCell.AccessoryType(rawValue: a)! }
        if let l = n.whole("indentationLevel") { c.indentationLevel = l }
        if let w = n.number("indentationWidth") { c.indentationWidth = w }
        if let b = n.bool("shouldIndentWhileEditing") { c.shouldIndentWhileEditing = b }
        if let b = n.bool("showsReorderControl") { c.showsReorderControl = b }
        if let i = n.kid("separatorInset") { c.separatorInset = insets(i) }
        if let v = n.kid("backgroundView"), let o = object(v) as? UIView { c.backgroundView = o }
        if let v = n.kid("selectedBackgroundView"), let o = object(v) as? UIView { c.selectedBackgroundView = o }
        if let v = n.kid("accessoryView"), let o = object(v) as? UIView { c.accessoryView = o }
        if let v = n.kid("editingAccessoryView"), let o = object(v) as? UIView { c.editingAccessoryView = o }
    }

    var collectionLayout: UICollectionViewLayout {
        guard let l = at.kid("collectionViewLayout"), let o = object(l) as? UICollectionViewLayout else { return UICollectionViewFlowLayout() }
        return o
    }
    func read(_ l: UICollectionViewLayout) { stands(l) }
    func read(_ l: UICollectionViewFlowLayout) {
        if let v = at.number("minimumLineSpacing") { l.minimumLineSpacing = v }
        if let v = at.number("minimumInteritemSpacing") { l.minimumInteritemSpacing = v }
        if let d = pick(at["scrollDirection"], ["vertical", "horizontal"]) { l.scrollDirection = UICollectionView.ScrollDirection(rawValue: d)! }
        if let s = at.kid("itemSize") { l.itemSize = size(s) }
        if let s = at.kid("estimatedItemSize") { l.estimatedItemSize = size(s) } else if at.bool("automaticEstimatedItemSize") == true { l.estimatedItemSize = UICollectionViewFlowLayout.automaticSize }
        if let s = at.kid("headerReferenceSize") { l.headerReferenceSize = size(s) }
        if let s = at.kid("footerReferenceSize") { l.footerReferenceSize = size(s) }
        if let i = at.kid("sectionInset") { l.sectionInset = insets(i) }
        if let b = at.bool("sectionHeadersPinToVisibleBounds") { l.sectionHeadersPinToVisibleBounds = b }
        if let b = at.bool("sectionFootersPinToVisibleBounds") { l.sectionFootersPinToVisibleBounds = b }
    }
    func read(_ c: UICollectionView) {
        let n = at
        if let b = n.bool("allowsSelection") { c.allowsSelection = b }
        if let b = n.bool("allowsMultipleSelection") { c.allowsMultipleSelection = b }
        if let b = n.bool("prefetchingEnabled") { c.isPrefetchingEnabled = b }
        if let v = n.kid("backgroundView"), let o = object(v) as? UIView { c.backgroundView = o }
        for k in n.all("cells") { if let id = k["reuseIdentifier"] { c.register(UINib(k, seat), forCellWithReuseIdentifier: id) } }
        for (key, kind) in [("sectionHeaderView", UICollectionView.elementKindSectionHeader), ("sectionFooterView", UICollectionView.elementKindSectionFooter)] { if let k = n.kid(key), let id = k["reuseIdentifier"] { c.register(UINib(k, seat), forSupplementaryViewOfKind: kind, withReuseIdentifier: id) } }
    }
    func read(_ c: UICollectionViewCell) {
        // Before there was an element for its content it was called like any view.
        if let b = at.kid("contentView") { within(b, c.contentView) { read(c.contentView) } }
        if let v = at.kid("backgroundView"), let o = object(v) as? UIView { c.backgroundView = o }
        if let v = at.kid("selectedBackgroundView"), let o = object(v) as? UIView { c.selectedBackgroundView = o }
    }
}
