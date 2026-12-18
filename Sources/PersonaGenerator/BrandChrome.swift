#if canImport(SwiftUI)
import SwiftUI

enum BrandChrome {
    static let navy = Color(red: 0.05, green: 0.09, blue: 0.18)
    static let glassBlue = Color(red: 0.25, green: 0.45, blue: 0.72)
    static let gold = Color(red: 0.88, green: 0.72, blue: 0.38)
    static let cardBackground = Color(.secondarySystemGroupedBackground)
    static let heroGradient = LinearGradient(
        colors: [glassBlue.opacity(0.35), navy.opacity(0.15)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static func monogramGradient(seed: String) -> LinearGradient {
        let hash = seed.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        let hue = Double(hash % 360) / 360.0
        let accent = Color(hue: hue, saturation: 0.45, brightness: 0.75)
        return LinearGradient(colors: [accent, glassBlue], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

struct BrandNavTile: View {
    var body: some View {
        Image("BrandMark", bundle: .module)
            .resizable()
            .scaledToFit()
            .frame(width: 28, height: 28)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .accessibilityLabel("Persona Generator")
    }
}
#endif