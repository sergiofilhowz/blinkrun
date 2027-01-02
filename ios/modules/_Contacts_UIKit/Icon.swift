// Somebody beside a shortcut of an app

import Contacts
import UIKit

extension UIApplicationShortcutIcon {
    /// Their picture, or the first letters of their name. Nobody sees it, as there is no home screen.
    public convenience init(contact: CNContact) { self.init(type: .contact) }
}
