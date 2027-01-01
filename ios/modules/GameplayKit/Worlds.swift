// The states of a game, the things in it and what they are made of, ways through it, rules, and who plays against a person.

open class GKState: NSObject {
    open internal(set) weak var stateMachine: GKStateMachine?
    public override init() { super.init() }
    open func isValidNextState(_ c: AnyClass) -> Bool { true }
    open func didEnter(from s: GKState?) {}
    open func update(deltaTime t: TimeInterval) {}
    open func willExit(to s: GKState) {}
}
open class GKStateMachine: NSObject {
    private let states: [ObjectIdentifier: GKState]
    open private(set) var currentState: GKState?
    /// Of two of one class the last one stays.
    public init(states all: [GKState]) { states = Dictionary(all.map { (ObjectIdentifier(type(of: $0)), $0) }) { $1 }; super.init(); for s in all { s.stateMachine = self } }
    open func state<T: GKState>(forClass c: T.Type) -> T? { states[ObjectIdentifier(c)] as? T }
    open func canEnterState(_ c: AnyClass) -> Bool { currentState.map { states[ObjectIdentifier(c)] != nil && $0.isValidNextState(c) } ?? true }
    @discardableResult open func enter(_ c: AnyClass) -> Bool {
        guard canEnterState(c), let next = states[ObjectIdentifier(c)] else { return false }
        let was = currentState
        was?.willExit(to: next)
        currentState = next
        next.didEnter(from: was)
        return true
    }
    open func update(deltaTime t: TimeInterval) { currentState?.update(deltaTime: t) }
}

// MARK: Things

open class GKComponent: NSObject, NSCopying, NSSecureCoding {
    open internal(set) weak var entity: GKEntity?
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init() }
    open class var supportsSecureCoding: Bool { true }
    open func encode(with: NSCoder) {}
    open func copy(with: NSZone? = nil) -> Any { self }
    open func update(deltaTime t: TimeInterval) {}
    open func didAddToEntity() {}
    open func willRemoveFromEntity() {}
}
open class GKEntity: NSObject, NSCopying, NSSecureCoding {
    open private(set) var components: [GKComponent] = []
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init() }
    open class var supportsSecureCoding: Bool { true }
    open func encode(with: NSCoder) {}
    open func copy(with: NSZone? = nil) -> Any { self }
    open func component<T: GKComponent>(ofType t: T.Type) -> T? { components.first { type(of: $0) == t } as? T }
    /// It has one of each class. The one before isn't told that it goes, and one that another entity has stays there, too.
    open func addComponent(_ c: GKComponent) {
        components.removeAll { type(of: $0) == type(of: c) }
        components.append(c)
        c.entity = self
        c.didAddToEntity()
    }
    open func removeComponent<T: GKComponent>(ofType t: T.Type) {
        guard let i = components.firstIndex(where: { type(of: $0) == t }) else { return }
        components[i].willRemoveFromEntity()
        components.remove(at: i).entity = nil
    }
    open func update(deltaTime t: TimeInterval) { for c in components { c.update(deltaTime: t) } }
}
open class GKComponentSystem<C: GKComponent>: NSObject {
    public let componentClass: AnyClass
    open private(set) var components: [C] = []
    public override init() { componentClass = C.self }
    public init(componentClass c: AnyClass) { componentClass = c }
    open subscript(_ i: Int) -> C { components[i] }
    open func addComponent(_ c: C) { components.append(c) }
    open func addComponent(foundIn e: GKEntity) { for c in e.components where type(of: c) == componentClass { if let c = c as? C { components.append(c) } } }
    open func removeComponent(_ c: C) { components.removeAll { $0 === c } }
    open func removeComponent(foundIn e: GKEntity) { components.removeAll { one in e.components.contains { $0 === one } } }
    open func update(deltaTime t: TimeInterval) { for c in components { c.update(deltaTime: t) } }
}

// MARK: Ways

open class GKGraphNode: NSObject {
    open fileprivate(set) var connectedNodes: [GKGraphNode] = []
    public override init() { super.init() }
    open func addConnections(to all: [GKGraphNode], bidirectional both: Bool) { for n in all { connectedNodes.append(n); if both { n.connectedNodes.append(self) } } }
    open func removeConnections(to all: [GKGraphNode], bidirectional both: Bool) { for n in all { connectedNodes.removeAll { $0 === n }; if both { n.connectedNodes.removeAll { $0 === self } } } }
    open func cost(to n: GKGraphNode) -> Float { 1 }
    open func estimatedCost(to n: GKGraphNode) -> Float { 0 }
    open func findPath(to n: GKGraphNode) -> [GKGraphNode] { way(self, n) }
    open func findPath(from n: GKGraphNode) -> [GKGraphNode] { way(n, self) }
}
/// The shortest by A*, and nothing where there is none. Of two that promise the same, the one that went less far comes first, and then the later one:
/// so the way is Apple's too where several are as short.
private func way(_ from: GKGraphNode, _ to: GKGraphNode) -> [GKGraphNode] {
    var open: [(node: GKGraphNode, all: Float, far: Float)] = [(from, 0, 0)], cost: [ObjectIdentifier: Float] = [ObjectIdentifier(from): 0], came: [ObjectIdentifier: GKGraphNode] = [:], done: Set<ObjectIdentifier> = []
    while let i = open.indices.reversed().min(by: { (open[$0].all, open[$0].far) < (open[$1].all, open[$1].far) }) {
        let n = open.remove(at: i).node, id = ObjectIdentifier(n)
        if n === to { var r = [n]; while let b = came[ObjectIdentifier(r[0])] { r.insert(b, at: 0) }; return r }
        guard done.insert(id).inserted else { continue }
        for m in n.connectedNodes {
            let c = cost[id]! + n.cost(to: m), key = ObjectIdentifier(m)
            if c < cost[key] ?? .infinity { cost[key] = c; came[key] = n; open.append((m, c + m.estimatedCost(to: to), c)) }
        }
    }
    return []
}
open class GKGraphNode2D: GKGraphNode {
    open var position: SIMD2<Float>
    public init(point: SIMD2<Float>) { position = point }
    open override func cost(to n: GKGraphNode) -> Float { (n as? GKGraphNode2D).map { hypot($0.position.x - position.x, $0.position.y - position.y) } ?? 1 }
    open override func estimatedCost(to n: GKGraphNode) -> Float { (n as? GKGraphNode2D).map { hypot($0.position.x - position.x, $0.position.y - position.y) } ?? 0 }
}
open class GKGraphNode3D: GKGraphNode {
    open var position: SIMD3<Float>
    public init(point: SIMD3<Float>) { position = point }
    private func far(_ n: GKGraphNode3D) -> Float { let d = n.position - position; return (d.x * d.x + d.y * d.y + d.z * d.z).squareRoot() }
    open override func cost(to n: GKGraphNode) -> Float { (n as? GKGraphNode3D).map(far) ?? 1 }
    open override func estimatedCost(to n: GKGraphNode) -> Float { (n as? GKGraphNode3D).map(far) ?? 0 }
}
open class GKGridGraphNode: GKGraphNode {
    open internal(set) var gridPosition: SIMD2<Int32>
    public init(gridPosition p: SIMD2<Int32>) { gridPosition = p }
    private func far(_ n: GKGraphNode) -> Float? { (n as? GKGridGraphNode).map { hypot(Float($0.gridPosition.x - gridPosition.x), Float($0.gridPosition.y - gridPosition.y)) } }
    open override func cost(to n: GKGraphNode) -> Float { far(n) ?? 1 }
    open override func estimatedCost(to n: GKGraphNode) -> Float { far(n) ?? 0 }
}
open class GKGraph: NSObject {
    open private(set) var nodes: [GKGraphNode]?
    public override init() { nodes = [] }
    public init(_ all: [GKGraphNode]) { nodes = all }
    public convenience init(nodes all: [GKGraphNode]) { self.init(all) }
    open func add(_ all: [GKGraphNode]) { nodes = (nodes ?? []) + all.filter { n in nodes?.contains { $0 === n } != true } }
    open func remove(_ all: [GKGraphNode]) {
        for n in all { for m in nodes ?? [] { m.removeConnections(to: [n], bidirectional: true) } }
        nodes?.removeAll { n in all.contains { $0 === n } }
    }
    /// To the nearest one it can be: itself, where it is in the graph already.
    open func connectToLowestCostNode(node n: GKGraphNode, bidirectional both: Bool) { if let m = nodes?.min(by: { n.cost(to: $0) < n.cost(to: $1) }) { n.addConnections(to: [m], bidirectional: both) } }
    open func findPath(from a: GKGraphNode, to b: GKGraphNode) -> [GKGraphNode] { way(a, b) }
}
open class GKGridGraph<N: GKGridGraphNode>: GKGraph {
    public let gridOrigin: SIMD2<Int32>, gridWidth: Int, gridHeight: Int, diagonalsAllowed: Bool
    private var at: [SIMD2<Int32>: GKGridGraphNode] = [:]
    public init(fromGridStartingAt o: SIMD2<Int32>, width: Int32, height: Int32, diagonalsAllowed d: Bool, nodeClass: AnyClass) {
        (gridOrigin, gridWidth, gridHeight, diagonalsAllowed) = (o, Int(width), Int(height), d)
        super.init()
        var all: [GKGridGraphNode] = []
        for x in 0..<width { for y in 0..<height { let p = SIMD2<Int32>(o.x + x, o.y + y), n = (nodeClass as? GKGridGraphNode.Type).map { c in c == GKGridGraphNode.self ? GKGridGraphNode(gridPosition: p) : unready("a grid of an app's own nodes (GKGridGraph)") } ?? GKGridGraphNode(gridPosition: p); all.append(n); at[p] = n } }
        add(all)
        for n in all { join(n, both: false) }
    }
    public convenience init(fromGridStartingAt o: SIMD2<Int32>, width: Int32, height: Int32, diagonalsAllowed d: Bool) { self.init(fromGridStartingAt: o, width: width, height: height, diagonalsAllowed: d, nodeClass: GKGridGraphNode.self) }
    private func join(_ n: GKGridGraphNode, both: Bool) {
        for x in -1...1 as ClosedRange<Int32> { for y in -1...1 as ClosedRange<Int32> where (x, y) != (0, 0) && (diagonalsAllowed || x == 0 || y == 0) { if let m = at[SIMD2(n.gridPosition.x + x, n.gridPosition.y + y)] { n.addConnections(to: [m], bidirectional: both) } } }
    }
    open func node(atGridPosition p: SIMD2<Int32>) -> N? { at[p] as? N }
    open func connectToAdjacentNodes(node n: GKGridGraphNode) { at[n.gridPosition] = n; join(n, both: true) }
    open override func remove(_ all: [GKGraphNode]) { for n in all { if let g = n as? GKGridGraphNode { at[g.gridPosition] = nil } }; super.remove(all) }
}
open class GKObstacle: NSObject {}
open class GKCircleObstacle: GKObstacle { open var radius: Float, position = SIMD2<Float>(0, 0); public init(radius: Float) { self.radius = radius } }
open class GKPolygonObstacle: GKObstacle { private let points: [SIMD2<Float>]; public init(points: [SIMD2<Float>]) { self.points = points }; open var vertexCount: Int { points.count }; open func vertex(at i: Int) -> SIMD2<Float> { points[i] } }
open class GKObstacleGraph<N: GKGraphNode2D>: GKGraph { public let bufferRadius: Float, obstacles: [GKPolygonObstacle]; public init(obstacles: [GKPolygonObstacle], bufferRadius: Float) { (self.obstacles, self.bufferRadius) = (obstacles, bufferRadius); super.init(); unready("ways around obstacles (GKObstacleGraph)") as Void } }

// MARK: Rules

open class GKRule: NSObject {
    open var salience = 0
    private let fits: (GKRuleSystem) -> Bool, does: (GKRuleSystem) -> Void
    public init(blockPredicate: @escaping (GKRuleSystem) -> Bool, action: @escaping (GKRuleSystem) -> Void) { (fits, does) = (blockPredicate, action) }
    public convenience init(predicate p: NSPredicate, assertingFact f: any NSObjectProtocol, grade: Float) { self.init(blockPredicate: { p.evaluate(with: $0, substitutionVariables: $0.state as? [String: Any]) }, action: { $0.assertFact(f, grade: grade) }) }
    public convenience init(predicate p: NSPredicate, retractingFact f: any NSObjectProtocol, grade: Float) { self.init(blockPredicate: { p.evaluate(with: $0, substitutionVariables: $0.state as? [String: Any]) }, action: { $0.retractFact(f, grade: grade) }) }
    open func evaluatePredicate(in s: GKRuleSystem) -> Bool { fits(s) }
    open func performAction(in s: GKRuleSystem) { does(s) }
}
open class GKRuleSystem: NSObject {
    open private(set) var rules: [GKRule] = [], agenda: [GKRule] = [], executed: [GKRule] = []
    open private(set) var state = NSMutableDictionary()
    private var grades: [(fact: AnyHashable, own: Any, grade: Float)] = []
    public override init() { super.init() }
    open var facts: [Any] { grades.map(\.own) }
    open func add(_ r: GKRule) { add([r]) }
    open func add(_ all: [GKRule]) { rules += all; sort() }
    private func sort() { agenda = rules.filter { r in !executed.contains { $0 === r } }.enumerated().sorted { ($1.element.salience, $0.offset) < ($0.element.salience, $1.offset) }.map(\.element) }
    open func removeAllRules() { (rules, agenda, executed) = ([], [], []) }
    /// Each that fits acts once, the most salient first. After each, those are looked at again that didn't fit yet; one that did isn't.
    open func evaluate() {
        var fits: Set<ObjectIdentifier> = []
        while true {
            for r in agenda where !fits.contains(ObjectIdentifier(r)) && r.evaluatePredicate(in: self) { fits.insert(ObjectIdentifier(r)) }
            guard let r = agenda.first(where: { fits.contains(ObjectIdentifier($0)) }) else { return }
            agenda.removeAll { $0 === r }
            executed.append(r)
            r.performAction(in: self)
        }
    }
    open func reset() { (executed, grades) = ([], []); sort() }
    private func key(_ f: Any) -> AnyHashable { f as? AnyHashable ?? AnyHashable(ObjectIdentifier(f as AnyObject)) }
    open func grade(forFact f: Any) -> Float { grades.first { $0.fact == key(f) }?.grade ?? 0 }
    open func assertFact(_ f: Any, grade: Float = 1) { set(f, min(1, self.grade(forFact: f) + grade)) }
    open func retractFact(_ f: Any, grade: Float = 1) { set(f, max(0, self.grade(forFact: f) - grade)) }
    private func set(_ f: Any, _ g: Float) { let k = key(f); if let i = grades.firstIndex(where: { $0.fact == k }) { if g > 0 { grades[i].grade = g } else { grades.remove(at: i) } } else if g > 0 { grades.append((k, f, g)) } }
    open func minimumGrade(forFacts all: [Any]) -> Float { all.map { grade(forFact: $0) }.min() ?? 0 }
    open func maximumGrade(forFacts all: [Any]) -> Float { all.map { grade(forFact: $0) }.max() ?? 0 }
}

// MARK: Who plays against a person

public let GKGameModelMaxScore = 1 << 24, GKGameModelMinScore = -(1 << 24)
@objc public protocol GKGameModelUpdate: NSObjectProtocol { var value: Int { get set } }
@objc public protocol GKGameModelPlayer: NSObjectProtocol { var playerId: Int { get } }
@objc public protocol GKGameModel: NSObjectProtocol, NSCopying {
    var players: [any GKGameModelPlayer]? { get }
    var activePlayer: (any GKGameModelPlayer)? { get }
    func setGameModel(_ m: any GKGameModel)
    func gameModelUpdates(for player: any GKGameModelPlayer) -> [any GKGameModelUpdate]?
    func apply(_ u: any GKGameModelUpdate)
    @objc optional func score(for player: any GKGameModelPlayer) -> Int
    @objc optional func isWin(for player: any GKGameModelPlayer) -> Bool
    @objc optional func isLoss(for player: any GKGameModelPlayer) -> Bool
    @objc optional func unapplyGameModelUpdate(_ u: any GKGameModelUpdate)
}
@objc public protocol GKStrategist: NSObjectProtocol { var gameModel: (any GKGameModel)? { get set }; var randomSource: (any GKRandom)? { get set }; func bestMoveForActivePlayer() -> (any GKGameModelUpdate)? }
open class GKMinmaxStrategist: NSObject, GKStrategist {
    open var gameModel: (any GKGameModel)?, maxLookAheadDepth = 0, randomSource: (any GKRandom)?
    public override init() { super.init() }
    /// How good it is for a player once he has made it, as far ahead as is looked: he takes the best, the others what is worst for him.
    private func worth(_ m: any GKGameModel, _ u: any GKGameModelUpdate, _ p: any GKGameModelPlayer, _ depth: Int, _ low: Int, _ high: Int) -> Int {
        let next = m.copy(with: nil) as! any GKGameModel
        next.setGameModel(m)
        next.apply(u)
        if next.isWin?(for: p) == true { return GKGameModelMaxScore }
        if next.isLoss?(for: p) == true { return GKGameModelMinScore }
        guard depth > 1, let who = next.activePlayer, let all = next.gameModelUpdates(for: who), !all.isEmpty else { return next.score?(for: p) ?? 0 }
        let own = who.playerId == p.playerId
        var (low, high) = (low, high), best = own ? Int.min : Int.max
        for u in all {
            let w = worth(next, u, p, depth - 1, low, high)
            if own { best = max(best, w); low = max(low, w) } else { best = min(best, w); high = min(high, w) }
            if low >= high { break }
        }
        return best
    }
    private func ranked(_ p: any GKGameModelPlayer) -> [any GKGameModelUpdate] {
        guard let m = gameModel, let all = m.gameModelUpdates(for: p) else { return [] }
        for u in all { u.value = worth(m, u, p, maxLookAheadDepth, .min, .max) }
        let best = all.map(\.value).max()
        return all.filter { $0.value == best }
    }
    open func bestMove(for p: any GKGameModelPlayer) -> (any GKGameModelUpdate)? { let all = ranked(p); return randomSource.flatMap { r in all.isEmpty ? nil : all[r.nextInt(upperBound: all.count)] } ?? all.first }
    open func bestMoveForActivePlayer() -> (any GKGameModelUpdate)? { gameModel?.activePlayer.flatMap { bestMove(for: $0) } }
    open func randomMove(for p: any GKGameModelPlayer, fromNumberOfBestMoves n: Int) -> (any GKGameModelUpdate)? {
        guard let m = gameModel, let all = m.gameModelUpdates(for: p), !all.isEmpty else { return nil }
        for u in all { u.value = worth(m, u, p, maxLookAheadDepth, .min, .max) }
        let best = all.enumerated().sorted { ($1.element.value, $0.offset) < ($0.element.value, $1.offset) }.prefix(max(1, n))
        return best[(randomSource ?? GKRandomSource.sharedRandom()).nextInt(upperBound: best.count)].element
    }
}
open class GKMonteCarloStrategist: NSObject, GKStrategist { open var gameModel: (any GKGameModel)?, randomSource: (any GKRandom)?, budget = 0, explorationParameter = 0; public override init() { super.init() }; open func bestMoveForActivePlayer() -> (any GKGameModelUpdate)? { unready("moves that are found by playing at random (GKMonteCarloStrategist)") } }

// MARK: Who moves by himself

public protocol GKAgentDelegate: AnyObject { func agentWillUpdate(_ a: GKAgent); func agentDidUpdate(_ a: GKAgent) }
extension GKAgentDelegate { public func agentWillUpdate(_ a: GKAgent) {}; public func agentDidUpdate(_ a: GKAgent) {} }
open class GKGoal: NSObject {
    public convenience init(toReachTargetSpeed: Float) { self.init() }
    public convenience init(toSeekAgent: GKAgent) { self.init() }
    public convenience init(toFleeAgent: GKAgent) { self.init() }
    public convenience init(toWander: Float) { self.init() }
    public convenience init(toAvoid: [GKObstacle], maxPredictionTime: TimeInterval) { self.init() }
    public convenience init(toAvoid: [GKAgent], maxPredictionTime: TimeInterval) { self.init() }
    public convenience init(toSeparateFrom: [GKAgent], maxDistance: Float, maxAngle: Float) { self.init() }
    public convenience init(toAlignWith: [GKAgent], maxDistance: Float, maxAngle: Float) { self.init() }
    public convenience init(toCohereWith: [GKAgent], maxDistance: Float, maxAngle: Float) { self.init() }
    public convenience init(toInterceptAgent: GKAgent, maxPredictionTime: TimeInterval) { self.init() }
    public convenience init(toFollow: GKPath, maxPredictionTime: TimeInterval, forward: Bool) { self.init() }
    public convenience init(toStayOn: GKPath, maxPredictionTime: TimeInterval) { self.init() }
}
open class GKPath: NSObject { public let radius: Float, numPoints: Int; open var isCyclical: Bool; private let points: [SIMD2<Float>]; public init(points: [SIMD2<Float>], radius: Float, cyclical: Bool) { (self.points, self.radius, isCyclical, numPoints) = (points, radius, cyclical, points.count) }; open func float2(at i: Int) -> SIMD2<Float> { points[i] } }
open class GKBehavior: NSObject {
    private var weights: [(goal: GKGoal, weight: NSNumber)] = []
    public override init() { super.init() }
    public convenience init(goal: GKGoal, weight: Float) { self.init(); setWeight(weight, for: goal) }
    public convenience init(goals: [GKGoal]) { self.init(); for g in goals { setWeight(1, for: g) } }
    public convenience init(goals: [GKGoal], andWeights w: [NSNumber]) { self.init(); for (g, w) in zip(goals, w) { setWeight(w.floatValue, for: g) } }
    public convenience init(weightedGoals all: [GKGoal: NSNumber]) { self.init(); for (g, w) in all { setWeight(w.floatValue, for: g) } }
    open var goalCount: Int { weights.count }
    open func setWeight(_ w: Float, for g: GKGoal) { remove(g); weights.append((g, NSNumber(value: w))) }
    open func weight(for g: GKGoal) -> Float { weights.first { $0.goal === g }?.weight.floatValue ?? 0 }
    open func remove(_ g: GKGoal) { weights.removeAll { $0.goal === g } }
    open func removeAllGoals() { weights = [] }
}
open class GKAgent: GKComponent {
    open weak var delegate: (any GKAgentDelegate)?
    open var behavior: GKBehavior?, mass: Float = 1, radius: Float = 0.5, speed: Float = 0, maxAcceleration: Float = 1, maxSpeed: Float = 1
    /// Without a goal it stays where it is.
    open override func update(deltaTime t: TimeInterval) {
        delegate?.agentWillUpdate(self)
        if let b = behavior, b.goalCount > 0 { unready("things that move by themselves (GKAgent)") as Void }
        delegate?.agentDidUpdate(self)
    }
}
open class GKAgent2D: GKAgent { open var position = SIMD2<Float>(0, 0), rotation: Float = 0; open private(set) var velocity = SIMD2<Float>(0, 0) }
open class GKAgent3D: GKAgent { open var position = SIMD3<Float>(0, 0, 0), rightHanded = true; open private(set) var velocity = SIMD3<Float>(0, 0, 0) }

// MARK: What was decided before

open class GKDecisionNode: NSObject {
    fileprivate let attribute: Any
    fileprivate var branches: [(fits: (Any?) -> Bool, node: GKDecisionNode, weight: Int?)] = []
    fileprivate init(_ a: Any) { attribute = a }
    open func createBranch(value: NSNumber, attribute a: any NSObjectProtocol) -> Self { add({ ($0 as? NSNumber) == value }, a) }
    open func createBranch(predicate p: NSPredicate, attribute a: any NSObjectProtocol) -> Self { add({ p.evaluate(with: $0) }, a) }
    open func createBranch(weight w: Int, attribute a: any NSObjectProtocol) -> Self { add({ _ in false }, a, w) }
    private func add(_ f: @escaping (Any?) -> Bool, _ a: Any, _ w: Int? = nil) -> Self { let n = GKDecisionNode(a); branches.append((f, n, w)); return n as! Self }
}
open class GKDecisionTree: NSObject {
    open private(set) var rootNode: GKDecisionNode?
    open var randomSource: GKRandomSource = .sharedRandom()
    public init(attribute a: any NSObjectProtocol) { rootNode = GKDecisionNode(a) }
    public init(examples: [[any NSObjectProtocol]], actions: [any NSObjectProtocol], attributes: [any NSObjectProtocol]) { super.init(); unready("a decision tree that learns from examples") as Void }
    open func findAction(forAnswers all: [AnyHashable: any NSObjectProtocol]) -> (any NSObjectProtocol)? {
        guard var n = rootNode else { return nil }
        while !n.branches.isEmpty {
            let sum = n.branches.compactMap(\.weight).reduce(0, +)
            if sum > 0 { var r = randomSource.nextInt(upperBound: sum); n = n.branches.first { b in r -= b.weight ?? 0; return r < 0 }!.node; continue }
            let answer = (n.attribute as? AnyHashable).flatMap { all[$0] }
            guard let b = n.branches.first(where: { $0.fits(answer) }) else { return nil }
            n = b.node
        }
        return n.attribute as? any NSObjectProtocol
    }
}
