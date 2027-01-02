// Classes and members of the library that only a string names: they are there all the same.
import CoreData
import Foundation
import UIKit

var wrong = 0
func same<T: Equatable>(_ a: T, _ b: T, _ line: Int = #line) { if a != b { print("line \(line): \(a), not \(b)"); wrong += 1 } }
@MainActor func made(_ name: String) -> NSObject? { (NSClassFromString(name) as? NSObject.Type)?.init() }

// A class by its name, its values by theirs
let stepper = made("UIStepper")
same(stepper.map { NSStringFromClass(type(of: $0)) }, "UIStepper")
stepper?.setValue(7, forKey: "value")
stepper?.setValue(3, forKey: "stepValue")
same(stepper?.value(forKey: "value") as? Double, 7)
same(stepper?.value(forKeyPath: "stepValue") as? Double, 3)
same(stepper?.value(forKeyPath: "layer.cornerRadius") as? Double, 0)
same(stepper?.responds(to: NSSelectorFromString("awakeFromNib")), true)
same(stepper?.responds(to: NSSelectorFromString("noSuchThing")), false)
// What it overrides, and what it is
same((stepper as? UIView)?.intrinsicContentSize.height ?? 0 > 20, true)
same(stepper is UIControl, true)
same(stepper?.isKind(of: NSClassFromString("UIControl")!), true)
// What is called by its selector
let pages = made("UIPageControl")
pages?.setValue(5, forKey: "numberOfPages")
pages?.setValue(2, forKey: "currentPage")
same(pages?.value(forKey: "currentPage") as? Int, 2)
_ = pages?.perform(NSSelectorFromString("prepareForInterfaceBuilder"))
let controller = made("UIPageViewController")
same(controller?.responds(to: NSSelectorFromString("awakeFromNib")), true)
same((controller as? UIViewController)?.shouldPerformSegue(withIdentifier: "x", sender: nil), true)
// Who watches a value by its path
final class Watcher: NSObject {
    var heard: [String] = []
    override func observeValue(forKeyPath path: String?, of o: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
        heard.append("\(path ?? "") \(change?[.oldKey] as? Int ?? -1) \(change?[.newKey] as? Int ?? -1)")
    }
}
let watcher = Watcher(), progress: NSObject? = Progress(totalUnitCount: 10)
progress?.addObserver(watcher, forKeyPath: "completedUnitCount", options: [.old, .new], context: nil)
progress?.setValue(4, forKey: "completedUnitCount")
progress?.removeObserver(watcher, forKeyPath: "completedUnitCount")
same(watcher.heard, ["completedUnitCount 0 4"])
same(progress?.value(forKey: "fractionCompleted") as? Double, 0.4)
// Predicates, sorting and sums, whose paths are strings
let words = ["pear", "fig", "banana"] as NSArray
same(words.value(forKeyPath: "@max.length") as? Int, 6)
same(words.filtered(using: NSPredicate(format: "length > 3")) as? [String], ["pear", "banana"])
same(words.sortedArray(using: [NSSortDescriptor(key: "length", ascending: true)]) as? [String], ["fig", "pear", "banana"])
// A model made by hand, whose objects are of a class that it names
let name = NSAttributeDescription(), book = NSEntityDescription(), model = NSManagedObjectModel()
(name.name, name.attributeType, name.defaultValue) = ("name", .stringAttributeType, "untitled")
(book.name, book.managedObjectClassName, book.properties) = ("Book", "NSManagedObject", [name])
model.entities = [book]
let store = NSPersistentStoreCoordinator(managedObjectModel: model), context = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
_ = try store.addPersistentStore(ofType: NSInMemoryStoreType, configurationName: nil, at: nil)
context.persistentStoreCoordinator = store
let one = NSEntityDescription.insertNewObject(forEntityName: "Book", into: context)
same(one.value(forKey: "name") as? String, "untitled")
one.setValue("Tides", forKey: "name")
try context.save()
let asks = NSFetchRequest<NSManagedObject>(entityName: "Book")
asks.predicate = NSPredicate(format: "name BEGINSWITH 'T'")
same(try context.fetch(asks).count, 1)
// What an archive names
let kept = try NSKeyedArchiver.archivedData(withRootObject: UIColor.red, requiringSecureCoding: true)
same((try NSKeyedUnarchiver.unarchivedObject(ofClasses: [NSClassFromString("UIColor")!], from: kept) as? UIColor)?.cgColor.components ?? [], [1, 0, 0, 1])
// Members that Objective-C's objects are asked for
same((words as AnyObject).count, 3)
same((NSMutableString(string: "ab") as AnyObject).uppercased ?? "", "AB")
print(wrong == 0 ? "all right" : "\(wrong) wrong")
