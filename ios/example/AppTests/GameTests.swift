import GameplayKit
import XCTest

/// What a seed gives, which way is found, and who is asked when: the numbers are those of Apple's simulator.
final class GameTests: XCTestCase {
    func testWhatASeedGives() {
        func all(_ make: () -> GKRandomSource) -> ([Int], [Int], [Int], [Float], [Int]) {
            var s = make(); let ints = (0..<3).map { _ in s.nextInt() }
            s = make(); let six = (0..<8).map { _ in s.nextInt(upperBound: 6) }
            s = make(); let power = (0..<4).map { _ in s.nextInt(upperBound: 1024) }
            s = make(); let share = (0..<2).map { _ in s.nextUniform() }
            s = make(); return (ints, six, power, share, s.arrayByShufflingObjects(in: Array(0..<10)) as! [Int])
        }
        let t = all { GKMersenneTwisterRandomSource(seed: 42) }
        XCTAssertEqual(t.0, [-1051598979, -1550348359, -1064528257]); XCTAssertEqual(t.1, [1, 3, 3, 3, 4, 2, 1, 2]); XCTAssertEqual(t.2, [773, 654, 770, 139]); XCTAssertEqual(t.3, [0.7551556, 0.6390314]); XCTAssertEqual(t.4, [4, 1, 9, 2, 3, 0, 6, 5, 7, 8])
        let c = all { GKLinearCongruentialRandomSource(seed: 1) }
        XCTAssertEqual(c.0, [384748, -1151252339, -549383847]); XCTAssertEqual(c.1, [4, 5, 1, 3, 2, 5, 4, 0]); XCTAssertEqual(c.2, [0, 749, 893, 384]); XCTAssertEqual(c.3, [8.9526184e-05, 0.7319532]); XCTAssertEqual(c.4, [0, 3, 1, 2, 4, 5, 9, 7, 8, 6])
    }
    func testDistributions() {
        func source() -> GKRandomSource { GKMersenneTwisterRandomSource(seed: 42) }
        let die = GKRandomDistribution(randomSource: source(), lowestValue: 1, highestValue: 6), bell = GKGaussianDistribution(randomSource: source(), mean: 50, deviation: 10), cards = GKShuffledDistribution(randomSource: source(), lowestValue: 1, highestValue: 6)
        XCTAssertEqual((0..<10).map { _ in die.nextInt() }, [2, 4, 4, 4, 5, 3, 2, 3, 3, 5])
        XCTAssertEqual((0..<10).map { _ in bell.nextInt() }, [45, 55, 54, 43, 38, 21, 44, 56, 43, 73])
        XCTAssertEqual((0..<12).map { _ in cards.nextInt() }, [1, 4, 3, 6, 2, 5, 6, 3, 1, 5, 4, 2])
    }
    func testTheWayAroundAWall() {
        func way(_ diagonal: Bool) -> [SIMD2<Int32>] {
            let g = GKGridGraph<GKGridGraphNode>(fromGridStartingAt: [0, 0], width: 5, height: 5, diagonalsAllowed: diagonal)
            g.remove((1...3).map { g.node(atGridPosition: [2, $0])! })
            return g.findPath(from: g.node(atGridPosition: [0, 2])!, to: g.node(atGridPosition: [4, 2])!).map { ($0 as! GKGridGraphNode).gridPosition }
        }
        XCTAssertEqual(way(true), [[0, 2], [1, 3], [2, 4], [3, 3], [4, 2]])
        XCTAssertEqual(way(false), [[0, 2], [1, 2], [1, 1], [1, 0], [2, 0], [3, 0], [3, 1], [4, 1], [4, 2]])
    }
    private final class Part: GKComponent {
        var gone = 0
        override func willRemoveFromEntity() { gone += 1 }
    }
    private final class Off: GKState { override func isValidNextState(_ c: AnyClass) -> Bool { c == On.self } }
    private final class On: GKState { override func isValidNextState(_ c: AnyClass) -> Bool { false } }
    func testEntitiesAndStates() {
        let e = GKEntity(), a = Part(), b = Part()
        e.addComponent(a); e.addComponent(b)
        XCTAssertEqual(e.components.count, 1); XCTAssertTrue(e.component(ofType: Part.self) === b)
        XCTAssertEqual(a.gone, 0, "it isn't told")
        e.removeComponent(ofType: Part.self)
        XCTAssertEqual(b.gone, 1)
        let m = GKStateMachine(states: [Off(), On()])
        XCTAssertTrue(m.canEnterState(GKState.self)); XCTAssertFalse(m.enter(GKState.self))
        XCTAssertTrue(m.enter(Off.self)); XCTAssertTrue(m.enter(On.self)); XCTAssertFalse(m.enter(Off.self))
        XCTAssertTrue(m.currentState is On)
    }
    func testTheStreamOfAText() {
        func source() -> GKARC4RandomSource { GKARC4RandomSource(seed: Data("a".utf8)) }
        var s = source()
        XCTAssertEqual((0..<3).map { _ in s.nextInt() }, [280795166, 1121551691, 778939687])
        s = source()
        XCTAssertEqual((0..<8).map { _ in s.nextBool() }, [false, false, false, false, false, true, true, true])
        s = source()
        XCTAssertEqual((0..<3).map { _ in s.nextUniform() }, [0.06537772, 0.11820753, 0.52067846])
        let other = GKARC4RandomSource(seed: Data("seedling".utf8))
        XCTAssertEqual((0..<3).map { _ in other.nextInt() }, [-1525729543, -48325180, -1068780361])
        s = source(); s.dropValues(3)
        XCTAssertEqual(s.nextInt(), 507697541)
        s = source()
        XCTAssertEqual(s.arrayByShufflingObjects(in: Array(0..<10)) as? [Int], [4, 6, 2, 7, 9, 5, 8, 1, 0, 3])
    }
}
