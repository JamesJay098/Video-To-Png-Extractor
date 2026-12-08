import SwiftUI
import UniformTypeIdentifiers

struct HomeView: View {
    @Bindable var model: ExtractorViewModel
    @Binding var tab: Int
    @State private var importerOpen = false
    @State private var pickingFolder = false
    @FocusState private var frameFocused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                importSection
                if !model.videos.isEmpty { videosSection }
                ExtractSection(model: model, frameFocused: $frameFocused)
                if let batch = model.batch {
                    BatchCard(batch: batch, onCancel: model.cancel, onClose: { model.batch = nil })
                }
                DestinationSection(model: model)
                StorageSection(model: model)
            }
            .padding()
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.background.ignoresSafeArea())
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { frameFocused = false }
            }
        }
        .fileImporter(
            isPresented: $importerOpen, allowedContentTypes: pickingFolder ? [.folder] : [.movie, .video, .folder],
            allowsMultipleSelection: !pickingFolder
        ) { result in
            guard case .success(let urls) = result else { return }
            if pickingFolder { model.saveFallback(to: urls.first) } else { Task { await model.importURLs(urls) } }
        }
        .confirmationDialog(
            "A PNG with this name already exists.",
            isPresented: Binding(
                get: { model.pendingOverwrite != nil }, set: { if !$0 { model.pendingOverwrite = nil } }),
            titleVisibility: .visible
        ) {
            Button("Replace", role: .destructive) { model.resolveOverwrite(replace: true) }
            Button("Keep Both") { model.resolveOverwrite(replace: false) }
        }
        .alert(
            "Can't save beside the video",
            isPresented: Binding(get: { model.pendingNoPermission != nil }, set: { _ in })
        ) {
            Button("Save in App Storage") { model.saveFallback(to: nil) }
            Button("Choose Folder…") {
                pickingFolder = true
                importerOpen = true
            }
            Button("Cancel", role: .cancel) { model.pendingNoPermission = nil }
        } message: {
            Text(
                "iOS only lets the app write into folders you've given it access to. A single picked video grants access to that file alone. Import the whole folder to save beside it, or pick another place. The video won't be copied."
            )
        }
        .alert(
            "Something went wrong",
            isPresented: Binding(get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } })
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.errorMessage ?? "")
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.gradient)
                .frame(width: 56, height: 56)
                .overlay(Image(systemName: "film.stack").font(.title2.weight(.semibold)).foregroundStyle(.white))
            Text("Video to PNG").font(.largeTitle.bold()).fontDesign(.rounded)
            Spacer()
            Button {
                tab = 3
            } label: {
                Image(systemName: "gearshape").font(.title3).frame(width: 44, height: 44)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
            }
            .accessibilityLabel("About and settings")
        }
    }

    private var importSection: some View {
        VStack(spacing: 8) {
            Button {
                pickingFolder = false
                importerOpen = true
            } label: {
                Label(model.isImporting ? "Importing…" : "Import Videos", systemImage: "folder.fill")
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 18)
                    .background(Theme.gradient, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .foregroundStyle(.white)
            }
            .disabled(model.isImporting)
            Text(
                model.videos.isEmpty
                    ? "Pick videos or a whole folder. Only videos are imported."
                    : "\(model.videos.count) video\(model.videos.count == 1 ? "" : "s") imported"
            )
            .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var videosSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Imported Videos").font(.headline)
                Spacer()
                let all = model.selected.count == model.videos.count
                Button(all ? "Deselect All" : "Select All") { model.selectAll(!all) }.font(
                    .subheadline.weight(.semibold))
            }
            ForEach(model.videos) { item in
                VideoRow(item: item, onToggle: { model.toggle(item) }, onRemove: { model.remove(item) })
                if item.id != model.videos.last?.id { Divider() }
            }
        }
        .card()
    }
}

#Preview { HomeView(model: ExtractorViewModel(), tab: .constant(0)).preferredColorScheme(.dark) }
