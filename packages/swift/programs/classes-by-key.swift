// A class is asked for what it has by a key, as its objects are
import UIKit
private final class Shop: NSObject {
    @objc static let shared = Shop()
    @objc static var opened = 3
    @objc class func name() -> String { "shop" }
    @objc var town = "Rome"
}
@MainActor func classesByKey() {
    print(Shop.value(forKey: "shared") as? Shop === Shop.shared, Shop.value(forKeyPath: "shared.town") as Any, Shop.value(forKey: "opened") as Any, Shop.value(forKey: "name") as Any)
    print((UIApplication.value(forKeyPath: #keyPath(UIApplication.shared)) as? UIApplication) === UIApplication.shared)
    print(#keyPath(UIApplication.shared), #keyPath(UIScreen.main), #keyPath(UIDevice.current), #keyPath(NotificationCenter.default), #keyPath(FileManager.default), #keyPath(UserDefaults.standard), #keyPath(Shop.shared.town))
}
await classesByKey()
