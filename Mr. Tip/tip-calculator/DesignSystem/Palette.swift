import SwiftUI

enum Palette {
    static let paper = Color(red: 0.965, green: 0.953, blue: 0.925)
    static let card = Color(red: 0.995, green: 0.989, blue: 0.972)
    static let ink = Color(red: 0.14, green: 0.16, blue: 0.15)
    static let secondary = Color(red: 0.47, green: 0.48, blue: 0.44)
    static let line = Color(red: 0.87, green: 0.86, blue: 0.82)
    static let accent = Color(red: 0.83, green: 0.34, blue: 0.20)
    static let deep = Color(red: 0.15, green: 0.22, blue: 0.19)
    static let lime = Color(red: 0.83, green: 0.89, blue: 0.62)
}

struct Eyebrow: View {
    let text: String
    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 10, weight: .bold, design: .rounded))
            .tracking(1.7)
            .foregroundStyle(Palette.secondary)
    }
}

struct Rule: View {
    var body: some View { Rectangle().fill(Palette.line).frame(height: 1) }
}

struct PremiumButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.82 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.72), value: configuration.isPressed)
    }
}
