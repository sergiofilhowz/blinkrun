// What holding a phone to a reader opens

import CoreNFC
import UIKit

extension UIScene.ConnectionOptions {
    /// Nobody holds this one to a reader.
    public var nfcEvent: NFCWindowSceneEvent? { nil }
}
