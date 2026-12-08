import SwiftUI

struct RootView: View {
    @State private var model = ExtractorViewModel()
    @State private var tab = 0

    var body: some View {
        TabView(selection: $tab) {
            HomeView(model: model, tab: $tab)
                .tabItem { Label("Home", systemImage: "film.stack") }.tag(0)
            StoredFilesView(
                title: "My Files", folder: FileStore.videos,
                emptyText: "Videos copied into the app appear here when “Store imported videos in app storage” is on."
            )
            .tabItem { Label("My Files", systemImage: "folder.fill") }.tag(1)
            StoredFilesView(
                title: "PNGs", folder: FileStore.pngs, emptyText: "Frames saved to app storage appear here."
            )
            .tabItem { Label("PNGs", systemImage: "photo.stack") }.tag(2)
            AboutView()
                .tabItem { Label("About", systemImage: "info.circle") }.tag(3)
        }
        .tint(Theme.accent)
        .preferredColorScheme(.dark)
    }
}

#Preview { RootView() }
