import CoreMedia
import UIKit
import XCTest

/// Times as fractions, pieces of films and sounds, and the pictures of video they hold.
final class MediaTests: XCTestCase {
    private func t(_ v: Int64, _ s: Int32) -> CMTime { CMTime(value: v, timescale: s) }
    private func video() throws -> CMFormatDescription {
        var f: CMFormatDescription?
        XCTAssertEqual(CMVideoFormatDescriptionCreate(allocator: nil, codecType: kCMVideoCodecType_H264, width: 64, height: 48, extensions: nil, formatDescriptionOut: &f), 0)
        return try XCTUnwrap(f)
    }
    private func block(_ n: Int) throws -> CMBlockBuffer {
        var b: CMBlockBuffer?
        XCTAssertEqual(CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: n, blockAllocator: nil, customBlockSource: nil, offsetToData: 0, dataLength: n, flags: kCMBlockBufferAssureMemoryNowFlag, blockBufferOut: &b), kCMBlockBufferNoErr)
        return try XCTUnwrap(b)
    }
    private func sample(_ n: Int, _ first: CMSampleTimingInfo, size: Int) throws -> CMSampleBuffer {
        var s: CMSampleBuffer?
        let times = [first], sizes = [size]
        let r = CMSampleBufferCreateReady(allocator: nil, dataBuffer: try block(n * size), formatDescription: try video(), sampleCount: n, sampleTimingEntryCount: 1, sampleTimingArray: times, sampleSizeEntryCount: 1, sampleSizeArray: sizes, sampleBufferOut: &s)
        XCTAssertEqual(r, 0)
        return try XCTUnwrap(s)
    }

    func testTimesAreFractions() {
        let sum = t(1, 2) + t(1, 3)
        XCTAssertEqual(sum.value, 5)
        XCTAssertEqual(sum.timescale, 6)
        XCTAssertEqual(CMTimeCompare(t(1, 2), t(300, 600)), 0)
        XCTAssertEqual(t(1, 3).convertScale(1000, method: .roundHalfAwayFromZero).value, 333)
        XCTAssertTrue(t(1, 3).convertScale(1000, method: .roundHalfAwayFromZero).hasBeenRounded)
        XCTAssertEqual(CMTimeMultiplyByRatio(t(1, 2), multiplier: 2, divisor: 3).seconds, 1 / 3.0, accuracy: 1e-9)
        XCTAssertTrue(CMTime.negativeInfinity < t(0, 1) && t(0, 1) < .positiveInfinity)
        XCTAssertFalse((t(1, 2) + .indefinite).isNumeric)
    }

    func testRangesMeetAndMove() {
        let a = CMTimeRange(start: t(0, 10), duration: t(5, 10)), b = CMTimeRange(start: t(3, 10), end: t(9, 10))
        XCTAssertEqual(a.intersection(b), CMTimeRange(start: t(3, 10), duration: t(2, 10)))
        XCTAssertEqual(a.union(b).duration, t(9, 10))
        XCTAssertFalse(a.containsTime(a.end))
        XCTAssertEqual(CMTimeMapTimeFromRangeToRange(t(1, 10), fromRange: a, toRange: CMTimeRange(start: t(1, 1), duration: t(1, 1))).seconds, 1.2, accuracy: 1e-9)
        XCTAssertEqual(CMTimeClampToRange(t(8, 10), range: a), t(5, 10))
    }

    func testBlocksAreHeldInPieces() throws {
        let all = try XCTUnwrap({ var b: CMBlockBuffer?; CMBlockBufferCreateEmpty(allocator: nil, capacity: 2, flags: 0, blockBufferOut: &b); return b }() as CMBlockBuffer?)
        for i in 1...3 {
            let b = try block(i)
            try b.fillDataBytes(with: UInt8(i))
            try all.append(bufferReference: b)
        }
        XCTAssertEqual(all.dataLength, 6)
        XCTAssertFalse(all.isContiguous)
        XCTAssertEqual(try all.dataBytes(), Data([1, 2, 2, 3, 3, 3]))
        XCTAssertEqual(try all[1..<4].dataBytes(), Data([2, 2, 3]))
        XCTAssertEqual(try all.makeContiguous().dataLength, 6)
    }

    func testSamplesFollowTheFirst() throws {
        let s = try sample(3, CMSampleTimingInfo(duration: t(1, 30), presentationTimeStamp: t(10, 30), decodeTimeStamp: t(8, 30)), size: 4)
        XCTAssertEqual(s.totalSampleSize, 12)
        XCTAssertEqual(s.duration, t(3, 30))
        XCTAssertEqual(try s.sampleTimingInfo(at: 2).presentationTimeStamp, t(12, 30))
        XCTAssertEqual(try s.singleSampleBuffers().map(\.presentationTimeStamp), [t(10, 30), t(11, 30), t(12, 30)])
        s.sampleAttachments[0][.notSync] = true
        let said = CMSampleBufferGetSampleAttachmentsArray(s, createIfNecessary: false) as? [NSDictionary]
        XCTAssertEqual(said?.count, 3)
        XCTAssertEqual(said?[0][kCMSampleAttachmentKey_NotSync] as? Bool, true)
    }

    func testAQueueTellsWhenThereIsEnough() throws {
        let q = try CMBufferQueue(capacity: 3, handlers: .outputPTSSortedSampleBuffers)
        var told = 0
        _ = try q.installTrigger(condition: .whenBufferCountBecomesGreaterThan(1)) { _ in told += 1 }
        for p in [3, 1, 2] as [Int64] { try q.enqueue(sample(1, CMSampleTimingInfo(duration: t(1, 10), presentationTimeStamp: t(p, 10), decodeTimeStamp: .invalid), size: 4)) }
        XCTAssertEqual(told, 1)
        XCTAssertEqual(q.buffers.map { ($0 as! CMSampleBuffer).presentationTimeStamp.value }, [1, 2, 3])
        XCTAssertEqual(q.endPresentationTimeStamp, t(4, 10))
        XCTAssertThrowsError(try q.enqueue(sample(1, .invalid, size: 4)))
    }

    func testATimebaseRunsAtItsOwnRate() throws {
        var made: CMTimebase?
        CMTimebaseCreateWithSourceClock(allocator: nil, sourceClock: CMClockGetHostTimeClock(), timebaseOut: &made)
        let b = try XCTUnwrap(made)
        try b.setTime(t(5, 1))
        XCTAssertEqual(b.time.seconds, 5)
        try b.setRateAndAnchorTime(rate: 2, anchorTime: t(10, 1), referenceTime: t(100, 1))
        XCTAssertEqual(CMSyncConvertTime(t(101, 1), from: CMClockGetHostTimeClock(), to: b).seconds, 12, accuracy: 1e-6)
    }

    func testTheSizeStandsInTheParametersOfAFilm() throws {
        let sps: [UInt8] = [0x67, 0x42, 0xc0, 0x0a, 0xd9, 0x0f, 0x1b, 0x01, 0x10, 0, 0, 3, 0, 0x10, 0, 0, 3, 3, 0xc0, 0xf1, 0x22, 0x64], pps: [UInt8] = [0x68, 0xcb, 0x8c, 0xb2]
        var f: CMFormatDescription?
        let r = sps.withUnsafeBufferPointer { a in
            pps.withUnsafeBufferPointer { b in
                CMVideoFormatDescriptionCreateFromH264ParameterSets(allocator: nil, parameterSetCount: 2, parameterSetPointers: [a.baseAddress!, b.baseAddress!], parameterSetSizes: [a.count, b.count], nalUnitHeaderLength: 4, formatDescriptionOut: &f)
            }
        }
        XCTAssertEqual(r, 0)
        XCTAssertEqual(f?.mediaSubType, .h264)
        XCTAssertEqual(f?.dimensions.width, 48)
        XCTAssertEqual(f?.dimensions.height, 16)
    }

    func testPicturesOfVideoHaveTheirPlanes() throws {
        var b: CVPixelBuffer?
        let wanted: [CFString: Any] = [kCVPixelBufferIOSurfacePropertiesKey: NSDictionary()]
        XCTAssertEqual(CVPixelBufferCreate(nil, 64, 48, kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange, wanted as CFDictionary, &b), kCVReturnSuccess)
        let p = try XCTUnwrap(b)
        XCTAssertEqual(CVPixelBufferGetPlaneCount(p), 2)
        XCTAssertEqual(CVPixelBufferGetHeightOfPlane(p, 1), 24)
        XCTAssertGreaterThanOrEqual(CVPixelBufferGetBytesPerRowOfPlane(p, 1), 128)
        XCTAssertNotNil(CVPixelBufferGetIOSurface(p))
        let clean: [CFString: Any] = [kCVImageBufferCleanApertureWidthKey: 60, kCVImageBufferCleanApertureHeightKey: 40]
        CVBufferSetAttachment(p, kCVImageBufferCleanApertureKey, clean as CFDictionary, .shouldPropagate)
        XCTAssertEqual(CVImageBufferGetCleanRect(p), CGRect(x: 2, y: 4, width: 60, height: 40))
    }

    func testAPoolGivesMemoryAgain() throws {
        var pool: CVPixelBufferPool?, a: CVPixelBuffer?, b: CVPixelBuffer?
        let what: [CFString: Any] = [kCVPixelBufferWidthKey: 16, kCVPixelBufferHeightKey: 8, kCVPixelBufferPixelFormatTypeKey: kCVPixelFormatType_32BGRA], most = [kCVPixelBufferPoolAllocationThresholdKey: 1] as CFDictionary
        XCTAssertEqual(CVPixelBufferPoolCreate(nil, nil, what as CFDictionary, &pool), kCVReturnSuccess)
        let p = try XCTUnwrap(pool)
        XCTAssertEqual(CVPixelBufferPoolCreatePixelBuffer(nil, p, &a), kCVReturnSuccess)
        XCTAssertEqual(CVPixelBufferPoolCreatePixelBufferWithAuxAttributes(nil, p, most, &b), kCVReturnWouldExceedAllocationThreshold)
        XCTAssertNil(b)
    }
}
