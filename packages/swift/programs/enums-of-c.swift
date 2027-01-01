// What was wrong once: each of these as a Mac answers it.
import Foundation
do {
    print(String(reflecting: ComparisonResult.orderedAscending), ComparisonResult.orderedAscending, [ComparisonResult.orderedAscending], ComparisonResult.orderedSame as Any)
}
do {
    debugPrint(ComparisonResult.orderedDescending); print("\([ComparisonResult.orderedSame])", String(describing: ComparisonResult.orderedSame as ComparisonResult?))
}
do {
    struct S { var a = ComparisonResult.orderedSame; var b: ComparisonResult? = .orderedSame }; print(String(describing: S().a), S().b as Any)
}
do {
    print(String(reflecting: [ComparisonResult.orderedSame]), String(reflecting: ComparisonResult.orderedSame as ComparisonResult?), String(reflecting: (ComparisonResult.orderedSame, 1)))
}
do {
    dump(ComparisonResult.orderedSame); print(Mirror(reflecting: ComparisonResult.orderedSame).children.count)
}
do {
    print(String(reflecting: Calendar.Component.day), Calendar.Component.day, [Calendar.Component.day], String(reflecting: FileManager.SearchPathDirectory.documentDirectory))
}
do {
    let x = ComparisonResult.orderedSame; print("\(x)", "\(x as Any)", "\(x as ComparisonResult?)")
}
do {
    func g<T>(_ x: T) -> String { String(describing: x) + " " + String(reflecting: x) + " \(x)" }; print(g(ComparisonResult.orderedSame), g(ComparisonResult.orderedSame as Any))
}
do {
    var s = ""; print(ComparisonResult.orderedSame, to: &s); debugPrint(ComparisonResult.orderedSame, to: &s); print(s)
}
do {
    dump(ComparisonResult.orderedSame, name: "x"); dump([ComparisonResult.orderedSame]); dump(ComparisonResult.orderedSame as ComparisonResult?)
}
