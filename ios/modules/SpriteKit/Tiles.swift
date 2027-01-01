import UIKit
@_spi(Modules) import CoreGraphics

// A map of tiles: which picture each place has, by hand or by what lies around it.

@_foreign public enum SKTileDefinitionRotation: UInt, Sendable { case rotation0, rotation90, rotation180, rotation270 }
@_foreign public enum SKTileSetType: UInt, Sendable { case grid, isometric, hexagonalFlat, hexagonalPointy }
@_foreign public struct SKTileAdjacencyMask: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let adjacencyUp = Self(rawValue: 1), adjacencyUpperRight = Self(rawValue: 2), adjacencyRight = Self(rawValue: 4), adjacencyLowerRight = Self(rawValue: 8)
    public static let adjacencyDown = Self(rawValue: 16), adjacencyLowerLeft = Self(rawValue: 32), adjacencyLeft = Self(rawValue: 64), adjacencyUpperLeft = Self(rawValue: 128), adjacencyAll = Self(rawValue: 255)
    // An edge is where the tiles end on that side.
    public static let adjacencyUpEdge: Self = [.adjacencyLeft, .adjacencyLowerLeft, .adjacencyDown, .adjacencyLowerRight, .adjacencyRight], adjacencyDownEdge: Self = [.adjacencyLeft, .adjacencyUpperLeft, .adjacencyUp, .adjacencyUpperRight, .adjacencyRight]
    public static let adjacencyRightEdge: Self = [.adjacencyUp, .adjacencyUpperLeft, .adjacencyLeft, .adjacencyLowerLeft, .adjacencyDown], adjacencyLeftEdge: Self = [.adjacencyUp, .adjacencyUpperRight, .adjacencyRight, .adjacencyLowerRight, .adjacencyDown]
    public static let adjacencyUpperRightEdge: Self = [.adjacencyLeft, .adjacencyLowerLeft, .adjacencyDown], adjacencyLowerRightEdge: Self = [.adjacencyLeft, .adjacencyUpperLeft, .adjacencyUp]
    public static let adjacencyLowerLeftEdge: Self = [.adjacencyUp, .adjacencyUpperRight, .adjacencyRight], adjacencyUpperLeftEdge: Self = [.adjacencyRight, .adjacencyLowerRight, .adjacencyDown]
    public static let adjacencyUpperRightCorner = adjacencyAll.subtracting(.adjacencyLowerLeft), adjacencyLowerRightCorner = adjacencyAll.subtracting(.adjacencyUpperLeft), adjacencyLowerLeftCorner = adjacencyAll.subtracting(.adjacencyUpperRight), adjacencyUpperLeftCorner = adjacencyAll.subtracting(.adjacencyLowerRight)
}

@MainActor @preconcurrency open class SKTileDefinition: NSObject {
    open var textures: [SKTexture] = [], normalTextures: [SKTexture] = [], userData: NSMutableDictionary?, name: String?, size = CGSize.zero, timePerFrame: CGFloat = 0, placementWeight = 1
    open var rotation = SKTileDefinitionRotation.rotation0, flipVertically = false, flipHorizontally = false
    public override init() {}
    public init(texture t: SKTexture) { (textures, size) = ([t], t.size()) }
    public init(texture t: SKTexture, size: CGSize) { (textures, self.size) = ([t], size) }
    public init(texture t: SKTexture, normalTexture n: SKTexture, size: CGSize) { (textures, normalTextures, self.size) = ([t], [n], size) }
    public init(textures t: [SKTexture], size: CGSize, timePerFrame: CGFloat) { (textures, self.size, self.timePerFrame) = (t, size, timePerFrame) }
    public init(textures t: [SKTexture], normalTextures n: [SKTexture], size: CGSize, timePerFrame: CGFloat) { (textures, normalTextures, self.size, self.timePerFrame) = (t, n, size, timePerFrame) }
}
@MainActor @preconcurrency open class SKTileGroupRule: NSObject {
    open var adjacency: SKTileAdjacencyMask, tileDefinitions: [SKTileDefinition], name: String?
    public init(adjacency a: SKTileAdjacencyMask, tileDefinitions d: [SKTileDefinition]) { (adjacency, tileDefinitions) = (a, d) }
}
@MainActor @preconcurrency open class SKTileGroup: NSObject {
    open var rules: [SKTileGroupRule], name: String?
    public init(rules: [SKTileGroupRule]) { self.rules = rules }
    public convenience init(tileDefinition d: SKTileDefinition) { self.init(rules: [SKTileGroupRule(adjacency: .adjacencyAll, tileDefinitions: [d])]) }
    open class func empty() -> Self { SKTileGroup(rules: []) as! Self }
    /// For what lies around it: the rule that says just that, or the one that wants the most of it.
    func picks(_ around: SKTileAdjacencyMask) -> SKTileDefinition? {
        let rule = rules.first { $0.adjacency == around } ?? rules.filter { around.isSuperset(of: $0.adjacency) }.max { $0.adjacency.rawValue.nonzeroBitCount < $1.adjacency.rawValue.nonzeroBitCount } ?? rules.first { $0.adjacency == .adjacencyAll } ?? rules.first
        guard let all = rule?.tileDefinitions, all.count > 1 else { return rule?.tileDefinitions.first }
        var n = Int.random(in: 0..<max(1, all.reduce(0) { $0 + $1.placementWeight }))
        return all.first { n -= $0.placementWeight; return n < 0 } ?? all[0]
    }
}
@MainActor @preconcurrency open class SKTileSet: NSObject {
    open var tileGroups: [SKTileGroup], name: String?, type: SKTileSetType, defaultTileGroup: SKTileGroup?, defaultTileSize = CGSize.zero
    public init(tileGroups g: [SKTileGroup]) { (tileGroups, type) = (g, .grid) }
    public init(tileGroups g: [SKTileGroup], tileSetType t: SKTileSetType) { (tileGroups, type) = (g, t) }
    public convenience init?(named n: String) { unready("the tiles of Xcode's editor (\(n))") }
    public convenience init?(from: URL) { unready("the tiles of Xcode's editor") }
}

@MainActor @preconcurrency open class SKTileMapNode: SKNode {
    open var tileSet: SKTileSet, tileSize: CGSize, anchorPoint = CGPoint(x: 0.5, y: 0.5), color = UIColor.white, colorBlendFactor: CGFloat = 0, blendMode = SKBlendMode.alpha, enableAutomapping = true
    open var lightingBitMask: UInt32 = 0
    open var shader: SKShader? { didSet { shader?.isUsed() } }
    open var numberOfColumns: Int { didSet { fits(oldValue, numberOfRows) } }
    open var numberOfRows: Int { didSet { fits(numberOfColumns, oldValue) } }
    private var tiles: [(group: SKTileGroup, own: SKTileDefinition?)?]
    public init(tileSet s: SKTileSet, columns c: Int, rows r: Int, tileSize z: CGSize) { (tileSet, tileSize, numberOfColumns, numberOfRows) = (s, z, c, r); tiles = Array(repeating: nil, count: c * r); super.init() }
    public convenience init(tileSet s: SKTileSet, columns c: Int, rows r: Int, tileSize z: CGSize, fillWith g: SKTileGroup) { self.init(tileSet: s, columns: c, rows: r, tileSize: z); fill(with: g) }
    public convenience init(tileSet s: SKTileSet, columns c: Int, rows r: Int, tileSize z: CGSize, tileGroupLayout all: [SKTileGroup]) { self.init(tileSet: s, columns: c, rows: r, tileSize: z); for (i, g) in all.enumerated() where i < tiles.count { tiles[i] = (g, nil) }; for i in tiles.indices { picks(i % c, i / c) } }
    public required init?(coder: NSCoder) { unready("a map of tiles out of an archive") }
    private func fits(_ c: Int, _ r: Int) { let old = tiles; tiles = (0..<(numberOfColumns * numberOfRows)).map { i in let (x, y) = (i % numberOfColumns, i / numberOfColumns); return x < c && y < r ? old[y * c + x] : nil } }
    private func at(_ c: Int, _ r: Int) -> Int? { c >= 0 && r >= 0 && c < numberOfColumns && r < numberOfRows ? r * numberOfColumns + c : nil }

    open func fill(with g: SKTileGroup?) { tiles = tiles.map { _ in g.map { ($0, nil) } }; for i in tiles.indices { picks(i % numberOfColumns, i / numberOfColumns) } }
    open func tileGroup(atColumn c: Int, row r: Int) -> SKTileGroup? { at(c, r).flatMap { tiles[$0]?.group } }
    open func tileDefinition(atColumn c: Int, row r: Int) -> SKTileDefinition? { at(c, r).flatMap { tiles[$0]?.own } }
    open func setTileGroup(_ g: SKTileGroup?, forColumn c: Int, row r: Int) {
        guard let i = at(c, r) else { return }
        tiles[i] = g.map { ($0, nil) }
        for y in (r - 1)...(r + 1) { for x in (c - 1)...(c + 1) where enableAutomapping || (x == c && y == r) { picks(x, y) } }
    }
    open func setTileGroup(_ g: SKTileGroup, andTileDefinition d: SKTileDefinition, forColumn c: Int, row r: Int) { if let i = at(c, r) { tiles[i] = (g, d) } }
    private func picks(_ c: Int, _ r: Int) {
        guard let i = at(c, r), let g = tiles[i]?.group else { return }
        var around: SKTileAdjacencyMask = enableAutomapping ? [] : .adjacencyAll
        if enableAutomapping { for (k, (x, y)) in [(0, 1), (1, 1), (1, 0), (1, -1), (0, -1), (-1, -1), (-1, 0), (-1, 1)].enumerated() where tileGroup(atColumn: c + x, row: r + y) === g { around.insert(SKTileAdjacencyMask(rawValue: 1 << UInt(k))) } }
        tiles[i] = (g, g.picks(around))
    }
    open var mapSize: CGSize {
        let (c, r, w, h) = (CGFloat(numberOfColumns), CGFloat(numberOfRows), tileSize.width, tileSize.height)
        switch tileSet.type {
        case .grid: return CGSize(width: c * w, height: r * h)
        case .isometric: return CGSize(width: (c + r) * w / 2, height: (c + r) * h / 2)
        case .hexagonalFlat: return CGSize(width: (c * 0.75 + 0.25) * w, height: (r + (numberOfColumns > 1 ? 0.5 : 0)) * h)
        case .hexagonalPointy: return CGSize(width: (c + (numberOfRows > 1 ? 0.5 : 0)) * w, height: (r * 0.75 + 0.25) * h)
        }
    }
    override var room: CGRect? { let s = mapSize; return CGRect(x: -anchorPoint.x * s.width, y: -anchorPoint.y * s.height, width: s.width, height: s.height) }
    open func centerOfTile(atColumn c: Int, row r: Int) -> CGPoint {
        let o = room!, (x, y, w, h) = (CGFloat(c), CGFloat(r), tileSize.width, tileSize.height)
        switch tileSet.type {
        case .grid: return CGPoint(x: o.minX + (x + 0.5) * w, y: o.minY + (y + 0.5) * h)
        case .isometric: return CGPoint(x: o.minX + (x + y + 1) * w / 2, y: o.midY + (y - x) * h / 2)
        case .hexagonalFlat: return CGPoint(x: o.minX + (x * 0.75 + 0.5) * w, y: o.minY + (y + 0.5 + (c % 2 == 0 ? 0 : 0.5)) * h)
        case .hexagonalPointy: return CGPoint(x: o.minX + (x + 0.5 + (r % 2 == 0 ? 0 : 0.5)) * w, y: o.minY + (y * 0.75 + 0.5) * h)
        }
    }
    private func tile(_ p: CGPoint) -> (Int, Int) {
        let o = room!, (x, y) = ((p.x - o.minX) / tileSize.width, (p.y - o.minY) / tileSize.height)
        switch tileSet.type {
        case .grid: return (Int(x.rounded(.down)), Int(y.rounded(.down)))
        case .isometric: let m = (p.y - o.midY) / tileSize.height; return (Int((x - m).rounded(.down)), Int((x + m).rounded(.down)))
        default: return (0..<numberOfRows).flatMap { r in (0..<numberOfColumns).map { ($0, r) } }.min { a, b in let (i, k) = (centerOfTile(atColumn: a.0, row: a.1), centerOfTile(atColumn: b.0, row: b.1)); return hypot(i.x - p.x, i.y - p.y) < hypot(k.x - p.x, k.y - p.y) } ?? (0, 0)
        }
    }
    open func tileColumnIndex(fromPosition p: CGPoint) -> Int { tile(p).0 }
    open func tileRowIndex(fromPosition p: CGPoint) -> Int { tile(p).1 }

    override var shows: Bool { true }
    private var age = 0.0
    override func live(_ seconds: Double) { age += seconds }
    override func paint(_ list: DisplayList, _ alpha: CGFloat) {
        for (i, t) in tiles.enumerated() {
            guard let d = t?.own, !d.textures.isEmpty else { continue }
            let p = centerOfTile(atColumn: i % numberOfColumns, row: i / numberOfColumns), s = d.size == .zero ? tileSize : d.size, k = d.timePerFrame > 0 ? Int(age / Double(d.timePerFrame)) % d.textures.count : 0, one = d.textures[k]
            list.save()
            list.transform(CGAffineTransform(translationX: p.x, y: p.y).rotated(by: -CGFloat(d.rotation.rawValue) * .pi / 2).scaledBy(x: d.flipHorizontally ? -1 : 1, y: d.flipVertically ? -1 : 1))
            list.picture(one.image, from: one.piece, in: CGRect(x: -s.width / 2, y: -s.height / 2, width: s.width, height: s.height), quality: one.filteringMode == .nearest ? .none : .default, blend: blendMode, alpha, filter: .dye(color, colorBlendFactor))
            list.restore()
        }
    }
}
