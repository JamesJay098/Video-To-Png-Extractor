import AVFoundation
import CoreImage
import ImageIO
import UIKit
import UniformTypeIdentifiers

enum ExtractionError: LocalizedError {
    case noVideoTrack, unreadable(String), frameOutOfRange(Int, Int), encodeFailed
    var errorDescription: String? {
        switch self {
        case .noVideoTrack: return "This file has no video track."
        case .unreadable(let m): return "The video couldn't be read: \(m)"
        case .frameOutOfRange(let f, let n): return "Frame \(f) doesn't exist; this video has \(n) frames."
        case .encodeFailed: return "The PNG couldn't be created."
        }
    }
}

struct VideoInfo {
    let duration: Double
    let size: CGSize
    let thumbnail: UIImage?
}

enum FrameExtractor {
    private static let context = CIContext(options: [.cacheIntermediates: false])

    static func info(url: URL) async throws -> VideoInfo {
        let asset = AVURLAsset(url: url)
        guard let track = try await asset.loadTracks(withMediaType: .video).first else {
            throw ExtractionError.noVideoTrack
        }
        let (natural, transform) = try await track.load(.naturalSize, .preferredTransform)
        let rect = CGRect(origin: .zero, size: natural).applying(transform)
        let duration = try await asset.load(.duration).seconds
        let gen = AVAssetImageGenerator(asset: asset)
        gen.appliesPreferredTrackTransform = true
        gen.maximumSize = CGSize(width: 240, height: 240)
        let thumb = try? await gen.image(at: .zero).image
        return VideoInfo(
            duration: duration.isFinite ? duration : 0, size: CGSize(width: abs(rect.width), height: abs(rect.height)),
            thumbnail: thumb.map { UIImage(cgImage: $0) })
    }

    static func countFrames(url: URL) async throws -> Int {
        let asset = AVURLAsset(url: url)
        guard let track = try await asset.loadTracks(withMediaType: .video).first else {
            throw ExtractionError.noVideoTrack
        }
        let reader = try AVAssetReader(asset: asset)
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: nil)
        output.alwaysCopiesSampleData = false
        reader.add(output)
        guard reader.startReading() else {
            throw ExtractionError.unreadable(reader.error?.localizedDescription ?? "unknown")
        }
        var count = 0
        var finished = false
        while !finished {
            autoreleasepool {
                if let sb = output.copyNextSampleBuffer() {
                    count += CMSampleBufferGetNumSamples(sb)
                } else {
                    finished = true
                }
            }
        }
        if reader.status == .failed {
            throw ExtractionError.unreadable(reader.error?.localizedDescription ?? "unknown")
        }
        return count
    }

    /// Decodes frames in display order and returns the exact 1-based frame as lossless PNG data.
    static func pngData(frame: Int, url: URL, name: String) async throws -> Data {
        let asset = AVURLAsset(url: url)
        guard let track = try await asset.loadTracks(withMediaType: .video).first else {
            throw ExtractionError.noVideoTrack
        }
        let transform = try await track.load(.preferredTransform)
        let hdr = (try? await track.load(.mediaCharacteristics))?.contains(.containsHDRVideo) ?? false
        let creation = try? await asset.load(.creationDate)?.load(.dateValue)

        let reader = try AVAssetReader(asset: asset)
        let format =
            hdr ? kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange : kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
        let output = AVAssetReaderTrackOutput(
            track: track, outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: format])
        output.alwaysCopiesSampleData = false
        reader.add(output)
        guard reader.startReading() else {
            throw ExtractionError.unreadable(reader.error?.localizedDescription ?? "unknown")
        }

        var index = 0
        var found: CVPixelBuffer?
        var finished = false
        while !finished {
            autoreleasepool {
                guard let sb = output.copyNextSampleBuffer() else {
                    finished = true
                    return
                }
                guard let pb = CMSampleBufferGetImageBuffer(sb) else { return }
                index += 1
                if index == frame {
                    found = pb
                    finished = true
                }
            }
            if Task.isCancelled {
                reader.cancelReading()
                throw CancellationError()
            }
        }
        let failed = reader.status == .failed
        reader.cancelReading()
        guard let pixelBuffer = found else {
            if failed { throw ExtractionError.unreadable(reader.error?.localizedDescription ?? "unknown") }
            throw ExtractionError.frameOutOfRange(frame, index)
        }

        let image = CIImage(cvPixelBuffer: pixelBuffer).oriented(orientation(for: transform))
        let bufferSpace = CVImageBufferGetColorSpace(pixelBuffer)?.takeUnretainedValue()
        let space =
            (bufferSpace?.model == .rgb ? bufferSpace : nil) ?? CGColorSpace(name: CGColorSpace.sRGB)
            ?? CGColorSpaceCreateDeviceRGB()
        guard
            let cg = context.createCGImage(image, from: image.extent, format: hdr ? .RGBA16 : .RGBA8, colorSpace: space)
        else { throw ExtractionError.encodeFailed }

        let data = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else {
            throw ExtractionError.encodeFailed
        }
        var png: [CFString: Any] = [
            kCGImagePropertyPNGDescription: "Frame \(frame) of \(name)", kCGImagePropertyPNGTitle: name,
        ]
        if let creation { png[kCGImagePropertyPNGCreationTime] = ISO8601DateFormatter().string(from: creation) }
        CGImageDestinationAddImage(dest, cg, [kCGImagePropertyPNGDictionary: png] as CFDictionary)
        guard CGImageDestinationFinalize(dest) else { throw ExtractionError.encodeFailed }
        return data as Data
    }

    private static func orientation(for t: CGAffineTransform) -> CGImagePropertyOrientation {
        switch (t.a, t.b, t.c, t.d) {
        case (0, 1, -1, 0): return .right
        case (0, -1, 1, 0): return .left
        case (-1, 0, 0, -1): return .down
        default: return .up
        }
    }
}
