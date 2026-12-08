import Foundation
import UniformTypeIdentifiers

enum VideoImporter {
    static func resolve(_ urls: [URL]) -> [URL] {
        var found: [URL] = []
        for url in urls {
            _ = url.startAccessingSecurityScopedResource()
            let isDir = (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
            if isDir {
                let e = FileManager.default.enumerator(
                    at: url, includingPropertiesForKeys: [.contentTypeKey, .isRegularFileKey],
                    options: [.skipsHiddenFiles, .skipsPackageDescendants])
                while let file = e?.nextObject() as? URL {
                    if isVideo(file) { found.append(file) }
                }
            } else if isVideo(url) {
                found.append(url)
            }
        }
        return found
    }

    static func isVideo(_ url: URL) -> Bool {
        let type =
            (try? url.resourceValues(forKeys: [.contentTypeKey]).contentType)
            ?? UTType(filenameExtension: url.pathExtension)
        guard let type else { return false }
        return type.conforms(to: .movie) || type.conforms(to: .video)
    }

    /// Copies (never moves) the original into Documents/Videos, keeping its name, bytes and dates.
    static func copyToApp(_ source: URL) throws -> URL {
        let dest = FileStore.uniqueURL(FileStore.videos.appendingPathComponent(source.lastPathComponent))
        var coordError: NSError?
        var copyError: Error?
        NSFileCoordinator().coordinate(readingItemAt: source, options: [], error: &coordError) { readURL in
            do {
                try FileManager.default.copyItem(at: readURL, to: dest)
                let attrs = try? FileManager.default.attributesOfItem(atPath: readURL.path)
                var keep: [FileAttributeKey: Any] = [:]
                if let c = attrs?[.creationDate] { keep[.creationDate] = c }
                if let m = attrs?[.modificationDate] { keep[.modificationDate] = m }
                try? FileManager.default.setAttributes(keep, ofItemAtPath: dest.path)
            } catch { copyError = error }
        }
        if let e = coordError ?? copyError { throw e }
        return dest
    }
}
