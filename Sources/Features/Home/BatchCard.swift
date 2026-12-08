import SwiftUI

struct BatchCard: View {
    let batch: BatchProgress
    let onCancel: () -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(batch.isRunning ? "Batch in Progress" : "Batch Finished").font(.headline)
                Spacer()
                Button(batch.isRunning ? "Cancel" : "Close", action: batch.isRunning ? onCancel : onClose)
                    .font(.subheadline.weight(.semibold))
            }
            ProgressView(value: batch.fraction).tint(Theme.accent)
            HStack {
                stat("Completed", batch.completed.count, .green)
                stat("Failed", batch.failed.count, .orange)
                stat("Remaining", batch.remaining, .secondary)
            }
            if let current = batch.current {
                Text("Processing \(current)").font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            ForEach(batch.failed) { f in
                VStack(alignment: .leading, spacing: 2) {
                    Text(f.name).font(.subheadline.weight(.semibold))
                    Text(f.reason).font(.caption).foregroundStyle(.orange)
                }
            }
        }
        .card()
    }

    private func stat(_ title: String, _ value: Int, _ color: Color) -> some View {
        VStack(spacing: 2) {
            Text("\(value)").font(.title3.bold().monospacedDigit()).foregroundStyle(color)
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    BatchCard(
        batch: BatchProgress(
            total: 40, completed: ["a", "b"],
            failed: [BatchFailure(name: "Clip.mov", reason: "Frame 3 doesn't exist; this video has 2 frames.")]),
        onCancel: {}, onClose: {}
    )
    .padding().preferredColorScheme(.dark)
}
