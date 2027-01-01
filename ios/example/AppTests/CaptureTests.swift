import AVFoundation
import HealthKit
import XCTest

/// A phone that is simulated has no camera: an app finds none, and goes on.
@MainActor final class CaptureTests: XCTestCase {
    private final class Hears: NSObject, AVCaptureMetadataOutputObjectsDelegate { func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) { XCTFail("there is nothing to see") } }
    func testThereIsNoCamera() {
        XCTAssertNil(AVCaptureDevice.default(for: .video))
        XCTAssertNil(AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back))
        XCTAssertTrue(AVCaptureDevice.DiscoverySession(deviceTypes: [.builtInWideAngleCamera, .builtInTripleCamera], mediaType: .video, position: .unspecified).devices.isEmpty)
        XCTAssertFalse(AVCaptureMultiCamSession.isMultiCamSupported)
    }
    func testASessionWithoutOne() {
        let s = AVCaptureSession(), codes = AVCaptureMetadataOutput(), pictures = AVCapturePhotoOutput(), hears = Hears()
        XCTAssertEqual(s.sessionPreset, .high)
        XCTAssertTrue(s.canAddOutput(codes))
        s.beginConfiguration(); s.addOutput(codes); s.addOutput(pictures); s.commitConfiguration()
        XCTAssertFalse(s.canAddOutput(codes))
        XCTAssertEqual(s.outputs.count, 2)
        codes.setMetadataObjectsDelegate(hears, queue: .main)
        XCTAssertEqual(codes.availableMetadataObjectTypes, [])
        XCTAssertNil(pictures.connection(with: .video))
        s.removeOutput(codes)
        XCTAssertTrue(s.canAddOutput(codes))
        let l = AVCaptureVideoPreviewLayer(session: s)
        XCTAssertTrue(l.session === s)
        XCTAssertEqual(l.videoGravity, .resizeAspect)
        XCTAssertNil(l.connection)
    }
    func testNames() {
        XCTAssertEqual(AVMetadataObject.ObjectType.qr.rawValue, "org.iso.QRCode")
        XCTAssertEqual(AVMetadataObject.ObjectType.ean13.rawValue, "org.gs1.EAN-13")
        XCTAssertEqual(AVCaptureDevice.DeviceType.builtInWideAngleCamera.rawValue, "AVCaptureDeviceTypeBuiltInWideAngleCamera")
        XCTAssertEqual(AVCaptureSession.Preset.hd1920x1080.rawValue, "AVCaptureSessionPreset1920x1080")
    }
}
