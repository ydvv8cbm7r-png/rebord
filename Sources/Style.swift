import SwiftUI

extension LevelKind {
    var color: Color { self == .volume ? .blue : .orange }
}

let videoColor = Color.pink

/// Pastille colorée contenant un symbole.
struct IconTile: View {
    let symbol: String
    let color: Color
    var size: CGFloat = 30

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
            .fill(LinearGradient(colors: [color.opacity(0.7), color],
                                 startPoint: .top, endPoint: .bottom))
            .frame(width: size, height: size)
            .overlay(
                Image(systemName: symbol)
                    .font(.system(size: size * 0.46, weight: .semibold))
                    .foregroundColor(.white)
            )
    }
}

/// Bloc arrondi qui regroupe des éléments.
struct Card<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) { content }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.primary.opacity(0.06)))
    }
}

/// Curseur épais, comme dans le Centre de contrôle : clique ou glisse dessus.
struct CapsuleSlider: View {
    let value: Double?
    let color: Color
    let symbol: String
    let change: (Double) -> Void

    var body: some View {
        GeometryReader { space in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.1))
                Capsule()
                    .fill(color)
                    .frame(width: max(space.size.height, space.size.width * CGFloat(value ?? 0)))
                Image(systemName: symbol)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: space.size.height)
            }
            .contentShape(Capsule())
            .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                guard value != nil else { return }
                change(min(1, max(0, Double(drag.location.x / space.size.width))))
            })
        }
        .frame(height: 26)
        .opacity(value == nil ? 0.4 : 1)
    }
}
