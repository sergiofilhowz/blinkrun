// Names of C's are texts where objects are asked for, and texts of Objective-C are names.
import AVFoundation
import UIKit

func namesInDictionaries() {
    let all: Any = [["NSFontNameAttribute": 1, "NSFontSizeAttribute": 2] as NSDictionary]
    let named = all as? [[UIFontDescriptor.AttributeName: Int]]
    print(named?.first?[.name] as Any, named?.first?[.size] as Any, all as? [[UIFontDescriptor.AttributeName: String]] as Any)
    let word: Any = "vide" as NSString
    print(word as? AVMediaType == .video, (word as? UIFont.TextStyle)?.rawValue as Any)
    print((AVMediaType.audio as NSString).length, AVMediaType.audio.rawValue)
    func raw<T: RawRepresentable>(_ t: T) -> T.RawValue { t.rawValue }
    print(raw(UIFont.TextStyle.body), raw(CALayerContentsGravity.center), raw(UIApplication.LaunchOptionsKey.url))
    print(NSArray(array: [UIFont.TextStyle.title1, UIFont.TextStyle.body]).componentsJoined(by: " "))
}
namesInDictionaries()
