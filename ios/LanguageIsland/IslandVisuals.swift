import SwiftUI

enum IslandTheme {
    static let green = Color(red: 0.12, green: 0.36, blue: 0.28)
    static let mint = Color(red: 0.83, green: 0.91, blue: 0.83)
    static let cream = Color(red: 0.98, green: 0.96, blue: 0.91)
    static let orange = Color(red: 0.95, green: 0.68, blue: 0.42)
}

struct IslandArt: View {
    let name: String
    var height: CGFloat = 128

    var body: some View {
        GeometryReader { proxy in
            Image(name)
                .resizable()
                .scaledToFill()
                .frame(width: proxy.size.width, height: proxy.size.height)
                .clipped()
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .accessibilityHidden(true)
    }
}
