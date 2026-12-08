import SwiftUI

struct ExtractSection: View {
    @Bindable var model: ExtractorViewModel
    var frameFocused: FocusState<Bool>.Binding

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Frame Number").font(.headline)
            HStack {
                TextField("1", text: $model.frameText)
                    .keyboardType(.numberPad)
                    .focused(frameFocused)
                    .font(.title2.weight(.semibold).monospacedDigit())
                if !model.frameText.isEmpty {
                    Button {
                        model.frameText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                }
            }
            .padding(14)
            .background(Theme.field, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.12)))
            Text(model.frameError ?? model.rangeText)
                .font(.subheadline)
                .foregroundStyle(model.frameError == nil ? Color.secondary : Color.orange)
            Button(action: model.extract) {
                Label(buttonTitle, systemImage: model.selected.count > 1 ? "square.stack.3d.down.right" : "viewfinder")
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 16)
                    .background(
                        model.canExtract ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Color.white.opacity(0.1)),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                    )
                    .foregroundStyle(.white)
            }
            .disabled(!model.canExtract)
            if model.isExtracting && model.batch == nil {
                HStack {
                    ProgressView()
                    Text("Decoding frames…").foregroundStyle(.secondary)
                    Spacer()
                    Button("Cancel", action: model.cancel)
                }
            }
            if let m = model.message {
                Label(m, systemImage: "checkmark.seal.fill").font(.footnote).foregroundStyle(Theme.accent)
            }
        }
        .card()
    }

    private var buttonTitle: String {
        let n = model.selected.count
        return n > 1 ? "Start Batch Extraction (\(n))" : "Extract Frame as PNG"
    }
}
