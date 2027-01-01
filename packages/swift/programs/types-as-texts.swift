// The types of content as they were named before `UTType`
import Foundation
import MobileCoreServices

func typesAsTexts() {
    let png = UTTypeCreatePreferredIdentifierForTag(kUTTagClassFilenameExtension, "png" as CFString, nil)!.takeRetainedValue()
    print(png, UTTypeCopyPreferredTagWithClass(png, kUTTagClassMIMEType)!.takeRetainedValue(), UTTypeCopyPreferredTagWithClass(png, kUTTagClassFilenameExtension)!.takeRetainedValue())
    let odd = UTTypeCreatePreferredIdentifierForTag(kUTTagClassFilenameExtension, "zzq" as CFString, nil)!.takeRetainedValue()
    print(odd, UTTypeCopyPreferredTagWithClass(odd, kUTTagClassMIMEType) == nil, UTTypeIsDynamic(odd), UTTypeIsDeclared(odd), UTTypeIsDeclared(png))
    print(UTTypeConformsTo(kUTTypePNG, kUTTypeImage), UTTypeConformsTo(kUTTypeImage, kUTTypePNG), UTTypeConformsTo(kUTTypePNG, kUTTypePNG), UTTypeEqual(kUTTypePNG, "PUBLIC.png" as CFString))
    print(UTTypeCopyAllTagsWithClass(kUTTypeHTML, kUTTagClassFilenameExtension)!.takeRetainedValue() as! [String], UTTypeCopyAllTagsWithClass(kUTTypeImage, kUTTagClassMIMEType) == nil)
    print((UTTypeCreateAllIdentifiersForTag(kUTTagClassMIMEType, "text/plain" as CFString, nil)?.takeRetainedValue() as? [String] ?? []).sorted())
    print(UTTypeCopyDescription(kUTTypePDF)!.takeRetainedValue(), UTTypeCopyDescription("not.a.type" as CFString) == nil)
    print(kUTTypeQuickTimeImage, kUTTypeTXNTextAndMultimediaData, kUTTypeInkText, kUTType3DContent, kUTTypeAliasRecord, kUTTypeJavaArchive, kUTTypeExecutable, kUTTypeElectronicPublication, kUTTypeMPEG4)
    print(kCFHTTPVersion1_0, kCFHTTPVersion1_1, kCFHTTPVersion2_0, kCFHTTPVersion3_0)
}
typesAsTexts()
