import SwiftUI

struct DestinationSection: View {
    @Bindable var model: ExtractorViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Extraction Destination").font(.headline)
            ForEach(ExtractionDestination.allCases) { option in
                Button {
                    model.destination = option
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: model.destination == option ? "largecircle.fill.circle" : "circle")
                            .font(.title3)
                            .foregroundStyle(model.destination == option ? Theme.accent : .secondary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(option.title).foregroundStyle(.primary)
                            Text(option.detail).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(model.destination == option ? .isSelected : [])
            }
        }
        .card()
    }
}
