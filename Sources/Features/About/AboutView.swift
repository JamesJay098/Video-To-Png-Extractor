import SwiftUI

struct AboutView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("How it works") {
                    info(
                        "number",
                        "Frame numbers start at 1. Frames are decoded in display order and counted one by one, so variable-frame-rate videos give the exact frame, never a nearby one."
                    )
                    info(
                        "photo",
                        "PNGs keep full resolution, orientation and the video's color profile. HDR frames are saved in 16-bit. The video's creation date is written into the PNG."
                    )
                    info(
                        "lock.shield",
                        "Originals are never moved, renamed, edited or deleted. With Video Storage on, the app saves a copy and keeps the original file's name and dates."
                    )
                    info(
                        "folder.badge.questionmark",
                        "iOS lets the app write beside a video only when you import its whole folder. If it can't, the app asks where else to save."
                    )
                    info("wifi.slash", "Everything runs on your iPhone. No account, no internet.")
                }
                .listRowBackground(Theme.card)
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("About")
        }
    }

    private func info(_ icon: String, _ text: String) -> some View {
        Label {
            Text(text).font(.subheadline)
        } icon: {
            Image(systemName: icon).foregroundStyle(Theme.accent)
        }
    }
}

#Preview { AboutView().preferredColorScheme(.dark) }
