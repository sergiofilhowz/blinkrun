import Foundation

// A protocol of Objective-C is for classes alone, without `AnyObject` being said.

@objc
public protocol ChartSet {
    var label: String { get set }
    @objc optional var hint: String { get }
}

@objc protocol ColouredSet: ChartSet { var colour: Int { get set } }

final class Line: NSObject, ColouredSet {
    var label: String
    var colour = 0
    init(_ label: String) { self.label = label }
}

final class Bars: ColouredSet {
    var label = "bars"
    var colour = 1
    let hint = "tall"
}

func rename<T: ChartSet>(_ set: T, to name: String) { set.label = name }

extension ColouredSet {
    func paint(_ colour: Int) { self.colour = colour }
}

struct Holder {
    weak var set: ChartSet?
    unowned var coloured: ColouredSet
}

let line = Line("line")
let sets: [any ColouredSet] = [line, Bars()]
sets.forEach { $0.label += "!" }
for set in sets { set.colour += 10; set.paint(set.colour * 2) }
rename(line, to: "renamed")
print(sets.map { "\($0.label) \($0.colour) \($0.hint ?? "-")" })

let holder = Holder(set: line, coloured: line)
holder.set?.label = "through a weak one"
holder.coloured.colour = 7
print(line.label, line.colour, holder.set === line, sets[0] === line, sets[1] === line)
print(ObjectIdentifier(sets[0]) == ObjectIdentifier(line))
