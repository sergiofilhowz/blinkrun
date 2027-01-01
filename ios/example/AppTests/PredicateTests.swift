import Foundation
import Testing

private final class Stop { var nights: Int; var name: String?; init(_ nights: Int, _ name: String? = nil) { (self.nights, self.name) = (nights, name) } }
private struct Trip { var name: String, age: Int32 = 5, nick: String? = nil, stops: [Stop] = [], hotel: Stop? = nil }

struct PredicateTests {
    private let trips = [Trip(name: "a"), Trip(name: "Bab", age: 1, nick: "x", stops: [Stop(1), Stop(4)], hotel: Stop(9, "Ritz"))]
    private func fits(_ p: Predicate<Trip>) throws -> [Bool] { try trips.map { try p.evaluate($0) } }

    @Test func aConditionSaysWhatFits() throws {
        #expect(try fits(#Predicate { $0.name == "a" }) == [true, false])
        #expect(try fits(#Predicate { trip in trip.name.contains("B") || trip.age < 2 }) == [false, true])
        #expect(try fits(#Predicate { $0.nick == nil }) == [true, false])
        #expect(try fits(#Predicate { $0.hotel?.name == "Ritz" }) == [false, true])
        #expect(try fits(#Predicate { ($0.hotel?.nights ?? 0) > 3 }) == [false, true])
        #expect(try fits(#Predicate { trip in if let hotel = trip.hotel { hotel.nights == 9 } else { true } }) == [true, true])
        #expect(try fits(#Predicate { $0.name.localizedStandardContains("BA") && !$0.stops.isEmpty }) == [false, true])
        #expect(try fits(#Predicate { $0.stops.filter { $0.nights > 2 }.count == 1 }) == [false, true])
        #expect(try fits(#Predicate { trip in trip.stops.allSatisfy { stop in stop.nights < 3 } }) == [true, false])
        #expect(try fits(#Predicate { (1...3).contains($0.age) }) == [false, true])
        #expect(try fits(.true) == [true, true])
    }
    @Test func whatIsOutsideIsReadOnce() throws {
        var name = "a"
        let least = 4, names = ["Bab", "c"]
        let p = #Predicate<Trip> { $0.name == name }
        name = "Bab"
        #expect(try fits(p) == [true, false])
        #expect(try fits(#Predicate { names.contains($0.name) && $0.stops.contains { $0.nights >= least } }) == [false, true])
        #expect(try fits(#Predicate { p.evaluate($0) || $0.age == 1 }) == [true, true])
    }
    @Test func anExpressionGivesAValue() throws {
        let count = #Expression<Trip, Int> { $0.stops.count }
        #expect(try trips.map { try count.evaluate($0) } == [0, 2])
        let two = #Predicate<Trip, Int> { trip, n in trip.stops.count == n }
        #expect(try two.evaluate(trips[1], 2))
    }
}
