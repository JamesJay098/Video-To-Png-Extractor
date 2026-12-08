import UIKit

struct VideoItem: Identifiable {
    let id = UUID()
    let sourceURL: URL
    let originalURL: URL
    let isAppCopy: Bool
    var duration: Double = 0
    var size: CGSize = .zero
    var frameCount: Int?
    var thumbnail: UIImage?
    var isSelected = true

    var name: String { originalURL.lastPathComponent }

    var durationText: String {
        let s = Int(duration.rounded())
        return s >= 3600
            ? String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60) : String(format: "%d:%02d", s / 60, s % 60)
    }

    var resolutionText: String { "\(Int(size.width))×\(Int(size.height))" }
}
