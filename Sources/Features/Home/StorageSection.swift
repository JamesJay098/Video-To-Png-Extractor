import SwiftUI

struct StorageSection: View {
    @Bindable var model: ExtractorViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Video Storage").font(.headline)
            Toggle("Store imported videos in app storage", isOn: $model.storeInApp)
                .tint(Theme.accent)
            Text(
                "When disabled, videos remain in their original locations and are not copied or modified. When enabled, videos are copied into the app's storage. Original files are never moved or deleted."
            )
            .font(.footnote).foregroundStyle(.secondary)
            Text("Applies to videos you import from now on.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .card()
    }
}
