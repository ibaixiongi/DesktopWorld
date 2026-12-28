import AVFoundation
import CoreGraphics
import CoreVideo
import Foundation
import WorldArt
import WorldCore

enum Movie {
    static func create(at url: URL) throws {
        let w = Showcase.width * 2, h = Showcase.height * 2, fps = 24
        let temp = url.deletingLastPathComponent().appendingPathComponent(".\(UUID().uuidString).mp4")
        defer { try? FileManager.default.removeItem(at: temp) }
        let writer = try AVAssetWriter(outputURL: temp, fileType: .mp4)
        let input = AVAssetWriterInput(
            mediaType: .video,
            outputSettings: [
                AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: w, AVVideoHeightKey: h,
                AVVideoCompressionPropertiesKey: [
                    AVVideoAverageBitRateKey: 5_200_000, AVVideoMaxKeyFrameIntervalKey: fps * 2,
                    AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
                ],
            ])
        input.expectsMediaDataInRealTime = false
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: input,
            sourcePixelBufferAttributes: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                kCVPixelBufferWidthKey as String: w, kCVPixelBufferHeightKey as String: h,
            ])
        writer.add(input)
        guard writer.startWriting() else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
        writer.startSession(atSourceTime: .zero)
        let town = Town(), art = Showcase()
        town.setDemo(true)
        let count = Int(Town.tourDuration) * fps
        for i in 0..<count {
            let deadline = Date(timeIntervalSinceNow: 20)
            while !input.isReadyForMoreMediaData && writer.status == .writing && Date() < deadline {
                Thread.sleep(forTimeInterval: 0.002)
            }
            try autoreleasepool {
                var buffer: CVPixelBuffer?
                guard input.isReadyForMoreMediaData, let pool = adaptor.pixelBufferPool,
                    CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer) == kCVReturnSuccess,
                    let buffer
                else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
                let cg = art.frame(town)
                guard let data = cg.dataProvider?.data, let source = CFDataGetBytePtr(data)
                else { throw CocoaError(.fileReadCorruptFile) }
                CVPixelBufferLockBaseAddress(buffer, [])
                let dest = CVPixelBufferGetBaseAddress(buffer)!
                let stride = CVPixelBufferGetBytesPerRow(buffer)
                for row in 0..<h {
                    memcpy(dest.advanced(by: row * stride), source.advanced(by: row * cg.bytesPerRow), w * 4)
                }
                CVPixelBufferUnlockBaseAddress(buffer, [])
                let timestamp = CMTime(value: Int64(i), timescale: CMTimeScale(fps))
                guard adaptor.append(buffer, withPresentationTime: timestamp) else {
                    throw writer.error ?? CocoaError(.fileWriteUnknown)
                }
            }
            if i % (fps * 6) == 0 { print("Rendered \(i/fps)s") }
            town.advance(1 / Double(fps))
        }
        input.markAsFinished()
        let signal = DispatchSemaphore(value: 0)
        writer.finishWriting { signal.signal() }
        guard signal.wait(timeout: .now() + 35) == .success, writer.status == .completed
        else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
        if FileManager.default.fileExists(atPath: url.path) {
            _ = try FileManager.default.replaceItemAt(url, withItemAt: temp)
        } else {
            try FileManager.default.moveItem(at: temp, to: url)
        }
    }
}
