import SwiftUI

struct VideoRow: View {
    let item: VideoItem
    let onToggle: () -> Void
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: item.isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(item.isSelected ? Theme.accent : .secondary)
            }
            .accessibilityLabel(item.isSelected ? "Deselect" : "Select")
            thumbnail
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name).font(.headline).lineLimit(1).truncationMode(.middle)
                Text("\(item.durationText) • \(item.resolutionText)")
                    .font(.subheadline).foregroundStyle(.secondary)
                HStack(spacing: 6) {
                    Text(item.frameCount.map { "\($0.formatted()) frames" } ?? "Counting frames…")
                    if item.isAppCopy { Text("• App copy").foregroundStyle(Theme.accent) }
                }
                .font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill").font(.title3).foregroundStyle(.secondary)
            }
            .accessibilityLabel("Remove from list")
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onToggle)
    }

    private var thumbnail: some View {
        Group {
            if let t = item.thumbnail {
                Image(uiImage: t).resizable().scaledToFill()
            } else {
                Theme.field.overlay(Image(systemName: "film").foregroundStyle(.secondary))
            }
        }
        .frame(width: 72, height: 48)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

#Preview {
    VideoRow(
        item: VideoItem(
            sourceURL: URL(fileURLWithPath: "/Movie.mp4"), originalURL: URL(fileURLWithPath: "/Movie.mp4"),
            isAppCopy: false, duration: 137, size: CGSize(width: 1920, height: 1080), frameCount: 3912), onToggle: {},
        onRemove: {}
    )
    .padding().background(Theme.card).preferredColorScheme(.dark)
}
