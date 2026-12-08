import Foundation

enum ExtractionDestination: String, CaseIterable, Identifiable {
    case besideOriginal, appStorage
    var id: String { rawValue }
    var title: String { self == .besideOriginal ? "Beside Original Video" : "In App Storage" }
    var detail: String {
        self == .besideOriginal
            ? "Movie.mp4 → Movie_Frame3.png in the same folder" : "Files → On My iPhone → Video to PNG → PNGs"
    }
}
