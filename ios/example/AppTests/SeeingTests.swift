import Vision
import VisionKit
import XCTest

/// Places in a picture, and a phone without a camera.
@MainActor final class SeeingTests: XCTestCase {
    func testPlacesInAPicture() {
        let r = CGRect(x: 0.25, y: 0.5, width: 0.5, height: 0.25)
        XCTAssertEqual(VNImageRectForNormalizedRect(r, 200, 100), CGRect(x: 50, y: 50, width: 100, height: 25))
        XCTAssertEqual(VNNormalizedRectForImageRect(CGRect(x: 50, y: 50, width: 100, height: 25), 200, 100), r)
        XCTAssertEqual(VNImagePointForNormalizedPoint(CGPoint(x: 0.5, y: 0.5), 200, 100), CGPoint(x: 100, y: 50))
        XCTAssertEqual(NormalizedRect(x: 0.25, y: 0.5, width: 0.5, height: 0.25).toImageCoordinates(CGSize(width: 200, height: 100), origin: .upperLeft), CGRect(x: 50, y: 25, width: 100, height: 25))
        XCTAssertEqual(VNDetectedObjectObservation(boundingBox: r).boundingBox, r)
    }
    func testRequestsAreMade() {
        let words = VNRecognizeTextRequest { r, _ in _ = (r.results as? [VNRecognizedTextObservation])?.compactMap { $0.topCandidates(1).first?.string } }
        XCTAssertEqual(words.recognitionLevel, .accurate)
        words.recognitionLanguages = ["pt-BR"]
        XCTAssertEqual(words.recognitionLanguages, ["pt-BR"])
        XCTAssertNil(words.results)
        XCTAssertNil((words as VNRequest).results)
        let codes = VNDetectBarcodesRequest(); codes.symbologies = [.qr]
        XCTAssertEqual(codes.symbologies, [.qr])
    }
    func testWhatARequestFoundIsOfItsOwnKind() {
        final class Found: VNRequest, @unchecked Sendable { override var results: [VNObservation]? { [VNFaceObservation(boundingBox: CGRect(x: 0, y: 0, width: 1, height: 0.5))] } }
        let r: VNRequest = Found()
        XCTAssertEqual((r.results as? [VNFaceObservation])?.first?.boundingBox.height, 0.5)
        XCTAssertNil(r.results as? [VNBarcodeObservation])
    }
    func testWhatIsNoPicture() {
        XCTAssertThrowsError(try VNImageRequestHandler(data: Data([1, 2, 3])).perform([VNDetectFaceRectanglesRequest()]))
    }
    /// Apple's simulator can't look for codes, and says so.
    func testCodesAreNotFound() async {
        let picture = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 40)).image { _ in }.cgImage!
        var heard: (any Error)?
        XCTAssertThrowsError(try VNImageRequestHandler(cgImage: picture).perform([VNDetectBarcodesRequest { heard = $1 }])) { XCTAssertEqual(($0 as NSError).code, VNError.Code.internalError.rawValue) }
        XCTAssertEqual(heard?.localizedDescription, "request VNDetectBarcodesRequest was cancelled")
        do { _ = try await DetectBarcodesRequest().perform(on: picture); XCTFail("codes are found") } catch { XCTAssertEqual((error as NSError).code, 8) }
    }
    func testThereIsNoCamera() {
        XCTAssertFalse(VNDocumentCameraViewController.isSupported)
        XCTAssertFalse(DataScannerViewController.isSupported)
        XCTAssertTrue(DataScannerViewController.isAvailable)
    }
    /// What Apple's simulator lacks a processor for says so, the same as there.
    func testWhatNoSimulatorCanDoFails() async throws {
        let picture = UIGraphicsImageRenderer(size: CGSize(width: 20, height: 20)).image { UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 20, height: 20)) }.cgImage!
        for r in [VNDetectFaceCaptureQualityRequest(), VNDetectHumanRectanglesRequest(), VNRecognizeAnimalsRequest(), VNGenerateForegroundInstanceMaskRequest(), VNGeneratePersonInstanceMaskRequest()] as [VNRequest] {
            XCTAssertThrowsError(try VNImageRequestHandler(cgImage: picture).perform([r])) { XCTAssertEqual(($0 as NSError).code, VNError.Code.internalError.rawValue) }
        }
        for r in [VNGenerateAttentionBasedSaliencyImageRequest(), VNGenerateObjectnessBasedSaliencyImageRequest(), VNCalculateImageAestheticsScoresRequest()] as [VNRequest] {
            XCTAssertThrowsError(try VNImageRequestHandler(cgImage: picture).perform([r])) { XCTAssertEqual(($0 as NSError).domain, NSOSStatusErrorDomain) }
        }
        do { _ = try await DetectFaceRectanglesRequest().perform(on: picture); XCTFail("a face was found") } catch { XCTAssertEqual(error.localizedDescription, "Could not create inference context") }
        do { _ = try await DetectBarcodesRequest().perform(on: picture); XCTFail("a code was read") } catch { XCTAssertEqual(error.localizedDescription, "Failed to create barcode detector.") }
    }
}
