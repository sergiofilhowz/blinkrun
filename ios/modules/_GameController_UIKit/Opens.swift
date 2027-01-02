// What a button of a game controller opens

import GameController
import UIKit

extension UIScene.ConnectionOptions {
    /// No controller is there that could open the app.
    public var gameControllerActivationContext: GCGameControllerActivationContext? { nil }
}
