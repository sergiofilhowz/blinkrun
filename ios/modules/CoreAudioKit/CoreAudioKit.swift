@_exported import AudioToolbox
@_exported import Foundation
@_exported import UIKit

// Pages on which instruments are found. There are none.

open class CABTMIDICentralViewController: UITableViewController { open override func viewDidAppear(_ a: Bool) { super.viewDidAppear(a); _noted("no instruments are found without wires") } }
open class CABTMIDILocalPeripheralViewController: UIViewController { open override func viewDidAppear(_ a: Bool) { super.viewDidAppear(a); _noted("no instruments are found without wires") } }
open class AUViewController: UIViewController {}
