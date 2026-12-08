import SwiftUI

enum Theme {
    static let background = Color(red: 0.04, green: 0.035, blue: 0.07)
    static let card = Color(red: 0.10, green: 0.09, blue: 0.15)
    static let field = Color(red: 0.06, green: 0.05, blue: 0.10)
    static let accent = Color(red: 0.62, green: 0.45, blue: 1.0)
    static let accentDeep = Color(red: 0.42, green: 0.22, blue: 0.92)
    static let gradient = LinearGradient(
        colors: [accent, accentDeep], startPoint: .topLeading, endPoint: .bottomTrailing)
}

struct CardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

extension View {
    func card() -> some View { modifier(CardModifier()) }
}
