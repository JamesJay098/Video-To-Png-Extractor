import SwiftUI

@MainActor
@Observable
final class ExtractorViewModel {
    var videos: [VideoItem] = []
    var frameText = "1"
    var isImporting = false
    var isExtracting = false
    var batch: BatchProgress?
    var message: String?
    var errorMessage: String?
    var pendingOverwrite: (data: Data, url: URL)?
    var pendingNoPermission: (data: Data, name: String)?
    private var task: Task<Void, Never>?

    var destination: ExtractionDestination =
        ExtractionDestination(rawValue: UserDefaults.standard.string(forKey: "destination") ?? "") ?? .besideOriginal
    {
        didSet { UserDefaults.standard.set(destination.rawValue, forKey: "destination") }
    }
    var storeInApp: Bool = UserDefaults.standard.bool(forKey: "storeInApp") {
        didSet { UserDefaults.standard.set(storeInApp, forKey: "storeInApp") }
    }

    var selected: [VideoItem] { videos.filter(\.isSelected) }
    var frame: Int? { Int(frameText.trimmingCharacters(in: .whitespaces)) }

    var rangeText: String {
        let s = selected
        if s.isEmpty { return "Select a video to see its frame range." }
        let counts = s.compactMap(\.frameCount)
        if counts.count < s.count { return "Counting frames…" }
        let minCount = counts.min() ?? 0
        if s.count == 1 { return "Available frames: 1 – \(minCount.formatted())" }
        return "Frames 1 – \(minCount.formatted()) exist in all \(s.count) selected videos"
    }

    var frameError: String? {
        guard let f = frame else { return frameText.isEmpty ? nil : "Enter a whole number." }
        if f < 1 { return "Frame numbers start at 1." }
        if selected.count == 1, let n = selected.first?.frameCount, f > n {
            return "This video has \(n.formatted()) frames."
        }
        return nil
    }

    var canExtract: Bool { !selected.isEmpty && frame != nil && frameError == nil && !isExtracting }

    func importURLs(_ urls: [URL]) async {
        let found = VideoImporter.resolve(urls)
        guard !found.isEmpty else {
            errorMessage = "No supported videos were found. Images, PDFs and other files are ignored."
            return
        }
        isImporting = true
        defer { isImporting = false }
        var skipped = 0
        for url in found where !videos.contains(where: { $0.originalURL == url }) {
            var source = url
            let copy = storeInApp
            if copy {
                do { source = try await Task.detached { try VideoImporter.copyToApp(url) }.value } catch {
                    skipped += 1
                    continue
                }
            }
            guard let info = try? await FrameExtractor.info(url: source) else {
                skipped += 1
                continue
            }
            videos.append(
                VideoItem(
                    sourceURL: source, originalURL: url, isAppCopy: copy, duration: info.duration, size: info.size,
                    thumbnail: info.thumbnail))
        }
        if skipped > 0 { errorMessage = "\(skipped) file(s) couldn't be opened as video and were skipped." }
        await countMissingFrames()
    }

    private func countMissingFrames() async {
        for item in videos where item.frameCount == nil {
            let n = (try? await FrameExtractor.countFrames(url: item.sourceURL)) ?? 0
            if let i = videos.firstIndex(where: { $0.id == item.id }) { videos[i].frameCount = n }
        }
    }

    func toggle(_ item: VideoItem) {
        if let i = videos.firstIndex(where: { $0.id == item.id }) { videos[i].isSelected.toggle() }
    }

    func selectAll(_ on: Bool) { for i in videos.indices { videos[i].isSelected = on } }

    func remove(_ item: VideoItem) { videos.removeAll { $0.id == item.id } }

    func outputName(for item: VideoItem, frame: Int) -> String {
        "\(item.originalURL.deletingPathExtension().lastPathComponent)_Frame\(frame).png"
    }

    func targetURL(for item: VideoItem, frame: Int) -> URL {
        let dir = destination == .besideOriginal ? item.originalURL.deletingLastPathComponent() : FileStore.pngs
        return dir.appendingPathComponent(outputName(for: item, frame: frame))
    }

    func extract() {
        guard let f = frame, canExtract else { return }
        let items = selected
        isExtracting = true
        message = nil
        task = Task {
            if items.count == 1, let item = items.first {
                await extractSingle(item, frame: f)
            } else {
                await runBatch(items, frame: f)
            }
            isExtracting = false
        }
    }

    func cancel() { task?.cancel() }

    private func extractSingle(_ item: VideoItem, frame: Int) async {
        do {
            let data = try await FrameExtractor.pngData(frame: frame, url: item.sourceURL, name: item.name)
            let url = targetURL(for: item, frame: frame)
            if FileManager.default.fileExists(atPath: url.path) {
                pendingOverwrite = (data, url)
                return
            }
            write(data, to: url, name: outputName(for: item, frame: frame))
        } catch is CancellationError {
            message = "Extraction cancelled."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func write(_ data: Data, to url: URL, name: String, replace: Bool = false) {
        do {
            try data.write(to: url, options: replace ? .atomic : .withoutOverwriting)
            message = "Saved \(url.lastPathComponent) to \(url.deletingLastPathComponent().lastPathComponent)."
        } catch {
            if destination == .besideOriginal && url.deletingLastPathComponent() != FileStore.pngs {
                pendingNoPermission = (data, name)
            } else {
                errorMessage = error.localizedDescription
            }
        }
    }

    func resolveOverwrite(replace: Bool) {
        guard let p = pendingOverwrite else { return }
        pendingOverwrite = nil
        write(p.data, to: replace ? p.url : FileStore.uniqueURL(p.url), name: p.url.lastPathComponent, replace: replace)
    }

    func saveFallback(to folder: URL?) {
        guard let p = pendingNoPermission else { return }
        pendingNoPermission = nil
        let dir = folder ?? FileStore.pngs
        let scoped = folder?.startAccessingSecurityScopedResource() ?? false
        defer { if scoped { folder?.stopAccessingSecurityScopedResource() } }
        do {
            let url = FileStore.uniqueURL(dir.appendingPathComponent(p.name))
            try p.data.write(to: url, options: .withoutOverwriting)
            message = "Saved \(url.lastPathComponent) to \(dir.lastPathComponent)."
        } catch { errorMessage = error.localizedDescription }
    }

    private func runBatch(_ items: [VideoItem], frame: Int) async {
        batch = BatchProgress(total: items.count)
        for item in items {
            if Task.isCancelled { break }
            batch?.current = item.name
            do {
                let data = try await FrameExtractor.pngData(frame: frame, url: item.sourceURL, name: item.name)
                let url = FileStore.uniqueURL(targetURL(for: item, frame: frame))
                do { try data.write(to: url, options: .withoutOverwriting) } catch {
                    throw ExtractionError.unreadable(
                        destination == .besideOriginal
                            ? "No permission to write beside the original. Import its folder, or choose In App Storage."
                            : error.localizedDescription)
                }
                batch?.completed.append(item.name)
            } catch is CancellationError {
                break
            } catch {
                batch?.failed.append(BatchFailure(name: item.name, reason: error.localizedDescription))
            }
        }
        batch?.current = nil
        batch?.isRunning = false
    }
}
