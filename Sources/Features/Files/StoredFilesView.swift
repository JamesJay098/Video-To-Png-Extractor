import ImageIO
import SwiftUI

struct StoredFilesView: View {
    let title: String
    let folder: URL
    let emptyText: String
    @State private var files: [URL] = []

    var body: some View {
        NavigationStack {
            List {
                if files.isEmpty {
                    ContentUnavailableView("Nothing here yet", systemImage: "tray", description: Text(emptyText))
                        .listRowBackground(Color.clear)
                }
                ForEach(files, id: \.self) { url in
                    HStack(spacing: 12) {
                        FileThumb(url: url)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(url.lastPathComponent).lineLimit(1).truncationMode(.middle)
                            Text(sizeText(url)).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        ShareLink(item: url) { Image(systemName: "square.and.arrow.up") }
                    }
                    .listRowBackground(Theme.card)
                }
                .onDelete { idx in
                    for i in idx { try? FileManager.default.removeItem(at: files[i]) }
                    reload()
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle(title)
            .safeAreaInset(edge: .bottom) {
                Text("Only copies kept inside this app are listed. Your originals are never touched.")
                    .font(.caption).foregroundStyle(.secondary).padding(8)
            }
            .onAppear(perform: reload)
            .refreshable { reload() }
        }
    }

    private func reload() { files = FileStore.files(in: folder) }

    private func sizeText(_ url: URL) -> String {
        let bytes = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        return ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
    }
}

private struct FileThumb: View {
    let url: URL
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Theme.field.overlay(
                    Image(systemName: url.pathExtension.lowercased() == "png" ? "photo" : "film").foregroundStyle(
                        Theme.accent))
            }
        }
        .frame(width: 52, height: 52)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .task {
            guard url.pathExtension.lowercased() == "png", let src = CGImageSourceCreateWithURL(url as CFURL, nil)
            else { return }
            let opts: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 160,
                kCGImageSourceCreateThumbnailWithTransform: true,
            ]
            if let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) {
                image = UIImage(cgImage: cg)
            }
        }
    }
}

#Preview {
    StoredFilesView(title: "PNGs", folder: FileStore.pngs, emptyText: "Frames saved to app storage appear here.")
        .preferredColorScheme(.dark)
}
