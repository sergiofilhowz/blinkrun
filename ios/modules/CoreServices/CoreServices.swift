@_exported import Foundation
import UniformTypeIdentifiers

// Types of content as texts, which they were before `UTType`
public let kUTTagClassFilenameExtension = "public.filename-extension" as CFString, kUTTagClassMIMEType = "public.mime-type" as CFString
public let kUTExportedTypeDeclarationsKey = "UTExportedTypeDeclarations" as CFString, kUTImportedTypeDeclarationsKey = "UTImportedTypeDeclarations" as CFString
public let kUTTypeIdentifierKey = "UTTypeIdentifier" as CFString, kUTTypeTagSpecificationKey = "UTTypeTagSpecification" as CFString, kUTTypeConformsToKey = "UTTypeConformsTo" as CFString
public let kUTTypeDescriptionKey = "UTTypeDescription" as CFString, kUTTypeIconFileKey = "UTTypeIconFile" as CFString, kUTTypeReferenceURLKey = "UTTypeReferenceURL" as CFString

private func kind(_ c: CFString) -> UTTagClass { UTTagClass(rawValue: c as String) }
public func UTTypeCreatePreferredIdentifierForTag(_ tagClass: CFString, _ tag: CFString, _ conformingTo: CFString?) -> Unmanaged<CFString>? {
    UTType(tag: tag as String, tagClass: kind(tagClass), conformingTo: conformingTo.flatMap { UTType($0 as String) }).map { .passRetained($0.identifier as CFString) }
}
public func UTTypeCreateAllIdentifiersForTag(_ tagClass: CFString, _ tag: CFString, _ conformingTo: CFString?) -> Unmanaged<CFArray>? {
    let all = UTType.types(tag: tag as String, tagClass: kind(tagClass), conformingTo: conformingTo.flatMap { UTType($0 as String) })
    return all.isEmpty ? nil : .passRetained(all.map(\.identifier) as CFArray)
}
public func UTTypeCopyPreferredTagWithClass(_ type: CFString, _ tagClass: CFString) -> Unmanaged<CFString>? {
    UTType(type as String)?.tags[kind(tagClass)]?.first.map { .passRetained($0 as CFString) }
}
public func UTTypeCopyAllTagsWithClass(_ type: CFString, _ tagClass: CFString) -> Unmanaged<CFArray>? { UTType(type as String)?.tags[kind(tagClass)].map { .passRetained($0 as CFArray) } }
public func UTTypeEqual(_ a: CFString, _ b: CFString) -> Bool { (a as String).lowercased() == (b as String).lowercased() }
public func UTTypeConformsTo(_ a: CFString, _ b: CFString) -> Bool {
    if UTTypeEqual(a, b) { return true }
    guard let a = UTType(a as String), let b = UTType(b as String) else { return false }
    return a.conforms(to: b)
}
public func UTTypeCopyDescription(_ type: CFString) -> Unmanaged<CFString>? { UTType(type as String)?.localizedDescription.map { .passRetained($0 as CFString) } }
public func UTTypeIsDeclared(_ type: CFString) -> Bool { UTType(type as String)?.isDeclared ?? false }
public func UTTypeIsDynamic(_ type: CFString) -> Bool { UTType(type as String)?.isDynamic ?? false }

public let kUTTypeItem = "public.item" as CFString, kUTTypeContent = "public.content" as CFString, kUTTypeCompositeContent = "public.composite-content" as CFString
public let kUTTypeMessage = "public.message" as CFString, kUTTypeContact = "public.contact" as CFString, kUTTypeArchive = "public.archive" as CFString
public let kUTTypeDiskImage = "public.disk-image" as CFString, kUTTypeData = "public.data" as CFString, kUTTypeDirectory = "public.directory" as CFString
public let kUTTypeResolvable = "com.apple.resolvable" as CFString, kUTTypeSymLink = "public.symlink" as CFString, kUTTypeExecutable = "public.executable" as CFString
public let kUTTypeMountPoint = "com.apple.mount-point" as CFString, kUTTypeAliasFile = "com.apple.alias-file" as CFString, kUTTypeAliasRecord = "com.apple.alias-record" as CFString
public let kUTTypeURLBookmarkData = "com.apple.bookmark" as CFString, kUTTypeURL = "public.url" as CFString, kUTTypeFileURL = "public.file-url" as CFString, kUTTypeText = "public.text" as CFString
public let kUTTypePlainText = "public.plain-text" as CFString, kUTTypeUTF8PlainText = "public.utf8-plain-text" as CFString
public let kUTTypeUTF16ExternalPlainText = "public.utf16-external-plain-text" as CFString, kUTTypeUTF16PlainText = "public.utf16-plain-text" as CFString
public let kUTTypeDelimitedText = "public.delimited-values-text" as CFString, kUTTypeCommaSeparatedText = "public.comma-separated-values-text" as CFString
public let kUTTypeTabSeparatedText = "public.tab-separated-values-text" as CFString, kUTTypeUTF8TabSeparatedText = "public.utf8-tab-separated-values-text" as CFString
public let kUTTypeRTF = "public.rtf" as CFString, kUTTypeHTML = "public.html" as CFString, kUTTypeXML = "public.xml" as CFString, kUTTypeSourceCode = "public.source-code" as CFString
public let kUTTypeAssemblyLanguageSource = "public.assembly-source" as CFString, kUTTypeCSource = "public.c-source" as CFString, kUTTypeObjectiveCSource = "public.objective-c-source" as CFString
public let kUTTypeSwiftSource = "public.swift-source" as CFString, kUTTypeCPlusPlusSource = "public.c-plus-plus-source" as CFString
public let kUTTypeObjectiveCPlusPlusSource = "public.objective-c-plus-plus-source" as CFString, kUTTypeCHeader = "public.c-header" as CFString
public let kUTTypeCPlusPlusHeader = "public.c-plus-plus-header" as CFString, kUTTypeJavaSource = "com.sun.java-source" as CFString, kUTTypeScript = "public.script" as CFString
public let kUTTypeAppleScript = "com.apple.applescript.text" as CFString, kUTTypeOSAScript = "com.apple.applescript.script" as CFString
public let kUTTypeOSAScriptBundle = "com.apple.applescript.script-bundle" as CFString, kUTTypeJavaScript = "com.netscape.javascript-source" as CFString
public let kUTTypeShellScript = "public.shell-script" as CFString, kUTTypePerlScript = "public.perl-script" as CFString, kUTTypePythonScript = "public.python-script" as CFString
public let kUTTypeRubyScript = "public.ruby-script" as CFString, kUTTypePHPScript = "public.php-script" as CFString, kUTTypeJSON = "public.json" as CFString
public let kUTTypePropertyList = "com.apple.property-list" as CFString, kUTTypeXMLPropertyList = "com.apple.xml-property-list" as CFString
public let kUTTypeBinaryPropertyList = "com.apple.binary-property-list" as CFString, kUTTypePDF = "com.adobe.pdf" as CFString, kUTTypeRTFD = "com.apple.rtfd" as CFString
public let kUTTypeFlatRTFD = "com.apple.flat-rtfd" as CFString, kUTTypeTXNTextAndMultimediaData = "com.apple.txn.text-multimedia-data" as CFString
public let kUTTypeWebArchive = "com.apple.webarchive" as CFString, kUTTypeImage = "public.image" as CFString, kUTTypeJPEG = "public.jpeg" as CFString
public let kUTTypeJPEG2000 = "public.jpeg-2000" as CFString, kUTTypeTIFF = "public.tiff" as CFString, kUTTypePICT = "com.apple.pict" as CFString, kUTTypeGIF = "com.compuserve.gif" as CFString
public let kUTTypePNG = "public.png" as CFString, kUTTypeQuickTimeImage = "com.apple.quicktime-image" as CFString, kUTTypeAppleICNS = "com.apple.icns" as CFString
public let kUTTypeBMP = "com.microsoft.bmp" as CFString, kUTTypeICO = "com.microsoft.ico" as CFString, kUTTypeRawImage = "public.camera-raw-image" as CFString
public let kUTTypeScalableVectorGraphics = "public.svg-image" as CFString, kUTTypeLivePhoto = "com.apple.live-photo" as CFString, kUTTypeAudiovisualContent = "public.audiovisual-content" as CFString
public let kUTTypeMovie = "public.movie" as CFString, kUTTypeVideo = "public.video" as CFString, kUTTypeAudio = "public.audio" as CFString
public let kUTTypeQuickTimeMovie = "com.apple.quicktime-movie" as CFString, kUTTypeMPEG = "public.mpeg" as CFString, kUTTypeMPEG2Video = "public.mpeg-2-video" as CFString
public let kUTTypeMPEG2TransportStream = "public.mpeg-2-transport-stream" as CFString, kUTTypeMP3 = "public.mp3" as CFString, kUTTypeMPEG4 = "public.mpeg-4" as CFString
public let kUTTypeMPEG4Audio = "public.mpeg-4-audio" as CFString, kUTTypeAppleProtectedMPEG4Audio = "com.apple.protected-mpeg-4-audio" as CFString
public let kUTTypeAppleProtectedMPEG4Video = "com.apple.protected-mpeg-4-video" as CFString, kUTTypeAVIMovie = "public.avi" as CFString
public let kUTTypeAudioInterchangeFileFormat = "public.aiff-audio" as CFString, kUTTypeWaveformAudio = "com.microsoft.waveform-audio" as CFString, kUTTypeMIDIAudio = "public.midi-audio" as CFString
public let kUTTypePlaylist = "public.playlist" as CFString, kUTTypeM3UPlaylist = "public.m3u-playlist" as CFString, kUTTypeFolder = "public.folder" as CFString
public let kUTTypeVolume = "public.volume" as CFString, kUTTypePackage = "com.apple.package" as CFString, kUTTypeBundle = "com.apple.bundle" as CFString
public let kUTTypePluginBundle = "com.apple.plugin" as CFString, kUTTypeSpotlightImporter = "com.apple.metadata-importer" as CFString
public let kUTTypeQuickLookGenerator = "com.apple.quicklook-generator" as CFString, kUTTypeXPCService = "com.apple.xpc-service" as CFString, kUTTypeFramework = "com.apple.framework" as CFString
public let kUTTypeApplication = "com.apple.application" as CFString, kUTTypeApplicationBundle = "com.apple.application-bundle" as CFString
public let kUTTypeApplicationFile = "com.apple.application-file" as CFString, kUTTypeUnixExecutable = "public.unix-executable" as CFString
public let kUTTypeWindowsExecutable = "com.microsoft.windows-executable" as CFString, kUTTypeJavaClass = "com.sun.java-class" as CFString, kUTTypeJavaArchive = "com.sun.java-archive" as CFString
public let kUTTypeSystemPreferencesPane = "com.apple.systempreference.prefpane" as CFString, kUTTypeGNUZipArchive = "org.gnu.gnu-zip-archive" as CFString
public let kUTTypeBzip2Archive = "public.bzip2-archive" as CFString, kUTTypeZipArchive = "public.zip-archive" as CFString, kUTTypeSpreadsheet = "public.spreadsheet" as CFString
public let kUTTypePresentation = "public.presentation" as CFString, kUTTypeDatabase = "public.database" as CFString, kUTTypeVCard = "public.vcard" as CFString
public let kUTTypeToDoItem = "public.to-do-item" as CFString, kUTTypeCalendarEvent = "public.calendar-event" as CFString, kUTTypeEmailMessage = "public.email-message" as CFString
public let kUTTypeInternetLocation = "com.apple.internet-location" as CFString, kUTTypeInkText = "com.apple.ink.inktext" as CFString, kUTTypeFont = "public.font" as CFString
public let kUTTypeBookmark = "public.bookmark" as CFString, kUTType3DContent = "public.3d-content" as CFString, kUTTypePKCS12 = "com.rsa.pkcs-12" as CFString
public let kUTTypeX509Certificate = "public.x509-certificate" as CFString, kUTTypeElectronicPublication = "org.idpf.epub-container" as CFString, kUTTypeLog = "public.log" as CFString
