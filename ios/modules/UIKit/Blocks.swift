import CoreGraphics

// Blocks of a text: what paragraphs keep free around them and how that looks, and the cells and tables that they stand in. A paragraph's style says which it is in.

/// What a block keeps free around what is in it, and how that looks: at its top, right, bottom and left.
nonisolated struct TableFrame {
    var margin: [CGFloat] = [0, 0, 0, 0], border: [CGFloat] = [0, 0, 0, 0], padding: [CGFloat] = [0, 0, 0, 0]
    var inks: [UIColor?] = [nil, nil, nil, nil], ground: UIColor?
    /// Which of them, counted in this order, are hundredths of the room that the block stands in.
    var shares: Set<Int> = []
    /// All three are a whole number of points together: the margin has what is added.
    func side(_ i: Int) -> CGFloat { (margin[i] + border[i] + padding[i]).rounded(.up) }
    /// In points, in so much room
    func within(_ room: CGFloat) -> Self {
        if shares.isEmpty { return self }
        var out = self
        for i in shares { out[i] = room.isFinite ? self[i] * room / 100 : 0 }
        return out
    }
    subscript(i: Int) -> CGFloat {
        get { i < 4 ? margin[i] : i < 8 ? border[i - 4] : padding[i - 8] }
        set { if i < 4 { margin[i] = newValue } else if i < 8 { border[i - 4] = newValue } else { padding[i - 8] = newValue } }
    }
}

open nonisolated class NSTextBlock: NSObject, NSSecureCoding, NSCopying, @unchecked Sendable {
    @_foreign("NSTextBlockValueType") public enum ValueType: Int, Sendable { case absolute, percentage }
    @_foreign("NSTextBlockDimension") public enum Dimension: Int, Sendable { case width = 0, minimumWidth = 1, maximumWidth = 2, height = 4, minimumHeight = 5, maximumHeight = 6 }
    @_foreign("NSTextBlockLayer") public enum Layer: Int, Sendable { case padding = -1, border = 0, margin = 1 }
    @_foreign("NSTextBlockVerticalAlignment") public enum VerticalAlignment: Int, Sendable { case top, middle, bottom, baseline }

    var frame = TableFrame(), sizes: [Dimension: (value: CGFloat, type: ValueType)] = [:]
    open var verticalAlignment = VerticalAlignment.top
    public override init() { super.init() }

    open func setValue(_ value: CGFloat, type: ValueType, for d: Dimension) { sizes[d] = (value, type) }
    open func value(for d: Dimension) -> CGFloat { sizes[d]?.value ?? 0 }
    open func valueType(for d: Dimension) -> ValueType { sizes[d]?.type ?? .absolute }
    open func setContentWidth(_ width: CGFloat, type: ValueType) { setValue(width, type: type, for: .width) }
    open var contentWidth: CGFloat { value(for: .width) }
    open var contentWidthValueType: ValueType { valueType(for: .width) }
    /// A size of what is in it, in points; nothing if nobody said it.
    func size(_ d: Dimension, of room: CGFloat) -> CGFloat? {
        guard let s = sizes[d], s.value > 0 else { return nil }
        return s.type == .absolute ? s.value : room.isFinite ? s.value * room / 100 : nil
    }

    /// The sides as a frame counts them: from the top around by the right.
    private static func side(_ e: CGRectEdge) -> Int { switch e { case .minYEdge: 0; case .maxXEdge: 1; case .maxYEdge: 2; case .minXEdge: 3 } }
    private static func place(_ l: Layer, _ side: Int) -> Int { side + (l == .margin ? 0 : l == .border ? 4 : 8) }
    open func setWidth(_ width: CGFloat, type: ValueType, for l: Layer) { for e in [CGRectEdge.minXEdge, .minYEdge, .maxXEdge, .maxYEdge] { setWidth(width, type: type, for: l, rectEdge: e) } }
    open func setWidth(_ width: CGFloat, type: ValueType, for l: Layer, rectEdge e: CGRectEdge) {
        let i = Self.place(l, Self.side(e))
        frame[i] = width
        if type == .percentage { frame.shares.insert(i) } else { frame.shares.remove(i) }
    }
    open func width(for l: Layer, rectEdge e: CGRectEdge) -> CGFloat { frame[Self.place(l, Self.side(e))] }
    open func widthValueType(for l: Layer, rectEdge e: CGRectEdge) -> ValueType { frame.shares.contains(Self.place(l, Self.side(e))) ? .percentage : .absolute }
    open var backgroundColor: UIColor? { get { frame.ground } set { frame.ground = newValue } }
    open func setBorderColor(_ c: UIColor?) { frame.inks = [c, c, c, c] }
    open func setBorderColor(_ c: UIColor?, rectEdge e: CGRectEdge) { frame.inks[Self.side(e)] = c }
    open func borderColor(for e: CGRectEdge) -> UIColor? { frame.inks[Self.side(e)] }

    /// A block that isn't a cell stands like the only one of a table that is as wide as its room.
    private(set) lazy var cell: NSTextTableBlock = {
        if let own = self as? NSTextTableBlock { return own }
        let t = NSTextTable()
        t.isAlone = true
        let c = NSTextTableBlock(table: t, startingRow: 0, rowSpan: 1, startingColumn: 0, columnSpan: 1)
        c.lone = self
        return c
    }()

    open class var supportsSecureCoding: Bool { true }
    private static let colours: Set<String> = ["ground", "ink0", "ink1", "ink2", "ink3"]
    public required init?(coder c: NSCoder) {
        super.init()
        for i in 0..<12 { frame[i] = CGFloat(c.decodeDouble(forKey: "side\(i)")) }
        frame.shares = Set((0..<12).filter { c.decodeBool(forKey: "share\($0)") })
        frame.inks = (0..<4).map { c.decodeObject(of: UIColor.self, forKey: "ink\($0)") }
        frame.ground = c.decodeObject(of: UIColor.self, forKey: "ground")
        for i in 0..<7 { if let d = Dimension(rawValue: i), c.containsValue(forKey: "size\(i)") { sizes[d] = (CGFloat(c.decodeDouble(forKey: "size\(i)")), c.decodeBool(forKey: "part\(i)") ? .percentage : .absolute) } }
        verticalAlignment = VerticalAlignment(rawValue: c.decodeInteger(forKey: "lies")) ?? .top
    }
    open func encode(with c: NSCoder) {
        for i in 0..<12 where frame[i] != 0 { c.encode(Double(frame[i]), forKey: "side\(i)") }
        for i in frame.shares { c.encode(true, forKey: "share\(i)") }
        for (i, ink) in frame.inks.enumerated() { if let ink { c.encode(ink, forKey: "ink\(i)") } }
        if let g = frame.ground { c.encode(g, forKey: "ground") }
        for (d, s) in sizes { c.encode(Double(s.value), forKey: "size\(d.rawValue)"); if s.type == .percentage { c.encode(true, forKey: "part\(d.rawValue)") } }
        if verticalAlignment != .top { c.encode(verticalAlignment.rawValue, forKey: "lies") }
    }
    open func copy(with zone: NSZone? = nil) -> Any { let b = NSTextBlock(); take(over: b); return b }
    fileprivate func take(over b: NSTextBlock) { (b.frame, b.sizes, b.verticalAlignment) = (frame, sizes, verticalAlignment) }
}

/// A table, which the cells name that are in it.
open nonisolated class NSTextTable: NSTextBlock, @unchecked Sendable {
    @_foreign("NSTextTableLayoutAlgorithm") public enum LayoutAlgorithm: Int, Sendable { case automatic, fixed }
    open var numberOfColumns = 0, layoutAlgorithm = LayoutAlgorithm.automatic, collapsesBorders = false, hidesEmptyCells = false
    /// Around one block that is no cell of an app's.
    var isAlone = false
    public override init() { super.init() }
    init(_ f: TableFrame, collapses: Bool) { super.init(); (frame, collapsesBorders) = (f, collapses) }
    public required init?(coder c: NSCoder) {
        super.init(coder: c)
        (numberOfColumns, layoutAlgorithm) = (c.decodeInteger(forKey: "columns"), LayoutAlgorithm(rawValue: c.decodeInteger(forKey: "layout")) ?? .automatic)
        (collapsesBorders, hidesEmptyCells) = (c.decodeBool(forKey: "collapses"), c.decodeBool(forKey: "hides"))
    }
    open override func encode(with c: NSCoder) {
        super.encode(with: c)
        c.encode(numberOfColumns, forKey: "columns"); c.encode(layoutAlgorithm.rawValue, forKey: "layout")
        c.encode(collapsesBorders, forKey: "collapses"); c.encode(hidesEmptyCells, forKey: "hides")
    }
    open override func copy(with zone: NSZone? = nil) -> Any {
        let t = NSTextTable()
        take(over: t)
        (t.numberOfColumns, t.layoutAlgorithm, t.collapsesBorders, t.hidesEmptyCells) = (numberOfColumns, layoutAlgorithm, collapsesBorders, hidesEmptyCells)
        return t
    }
}

/// A cell of a table. All paragraphs that are in it have the same one.
open nonisolated class NSTextTableBlock: NSTextBlock, @unchecked Sendable {
    public let table: NSTextTable, startingRow: Int, rowSpan: Int, startingColumn: Int, columnSpan: Int
    /// The block of an app's that this one only stands for.
    fileprivate(set) var lone: NSTextBlock? { didSet { if let lone { lone.take(over: self) } } }
    public init(table t: NSTextTable, startingRow row: Int, rowSpan: Int, startingColumn column: Int, columnSpan: Int) {
        (table, startingRow, self.rowSpan, startingColumn, self.columnSpan) = (t, row, rowSpan, column, columnSpan)
        super.init()
    }
    convenience init(_ t: NSTextTable, row: Int, rows: Int = 1, column: Int, columns: Int = 1, width w: CGFloat?, frame f: TableFrame, lies l: VerticalAlignment = .middle) {
        self.init(table: t, startingRow: row, rowSpan: rows, startingColumn: column, columnSpan: columns)
        (frame, verticalAlignment) = (f, l)
        if let w { setContentWidth(w, type: .absolute) }
        t.numberOfColumns = max(t.numberOfColumns, column + columns)
    }
    public required init?(coder c: NSCoder) {
        guard let t = c.decodeObject(of: NSTextTable.self, forKey: "table") else { return nil }
        (table, startingRow, rowSpan, startingColumn, columnSpan) = (t, c.decodeInteger(forKey: "row"), max(1, c.decodeInteger(forKey: "rows")), c.decodeInteger(forKey: "column"), max(1, c.decodeInteger(forKey: "columns")))
        super.init(coder: c)
    }
    open override func encode(with c: NSCoder) {
        super.encode(with: c)
        c.encode(table, forKey: "table")
        for (k, v) in [("row", row), ("rows", rows), ("column", column), ("columns", columns)] { c.encode(v, forKey: k) }
    }
    open override func copy(with zone: NSZone? = nil) -> Any {
        let b = NSTextTableBlock(table: table, startingRow: startingRow, rowSpan: rowSpan, startingColumn: startingColumn, columnSpan: columnSpan)
        take(over: b)
        return b
    }
    var row: Int { startingRow }
    var rows: Int { max(1, rowSpan) }
    var column: Int { startingColumn }
    var columns: Int { max(1, columnSpan) }
    /// Cells whose borders are one have the one at their right and the one under them from their neighbour.
    func side(_ i: Int) -> CGFloat { table.collapsesBorders ? frame.padding[i] + (i == 0 || i == 3 ? frame.border[i] : 0) : frame.side(i) }
    var sides: CGFloat { side(1) + side(3) }
    /// The same with all that it keeps free in points
    func within(_ room: CGFloat) -> NSTextTableBlock {
        let now = lone ?? self
        if lone == nil, frame.shares.isEmpty { return self }
        let b = copy() as! NSTextTableBlock
        now.take(over: b)
        b.frame = now.frame.within(room)
        return b
    }
}
