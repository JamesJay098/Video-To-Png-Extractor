import Foundation

struct BatchFailure: Identifiable {
    let id = UUID()
    let name: String
    let reason: String
}

struct BatchProgress {
    var total: Int
    var completed: [String] = []
    var failed: [BatchFailure] = []
    var current: String?
    var isRunning = true

    var done: Int { completed.count + failed.count }
    var remaining: Int { total - done }
    var fraction: Double { total == 0 ? 0 : Double(done) / Double(total) }
}
