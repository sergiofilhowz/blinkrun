import Foundation
func versions() {
    print(NSFoundationVersionNumber, kCFCoreFoundationVersionNumber)
    print(NSFoundationVersionNumber_iOS_8_0, NSFoundationVersionNumber_iOS_9_0, NSFoundationVersionNumber_iOS_7_1, NSFoundationVersionNumber_iOS_9_x_Max, NSFoundationVersionNumber_iOS_8_x_Max)
    print(kCFCoreFoundationVersionNumber_iOS_8_0, kCFCoreFoundationVersionNumber_iOS_9_0, kCFCoreFoundationVersionNumber_iOS_9_4, kCFCoreFoundationVersionNumber_iOS_8_x_Max)
}
versions()
