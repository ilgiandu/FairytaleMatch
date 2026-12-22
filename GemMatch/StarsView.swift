import SwiftUI

struct StarsView: View {
    let filled: Int
    var total: Int = 3
    var size: CGFloat = 18
    var spacing: CGFloat = 4
    var animated: Bool = false

    var body: some View {
        HStack(spacing: spacing) {
            ForEach(1...total, id: \.self) { index in
                starImage(for: index)
            }
        }
        .accessibilityLabel("\(filled) su \(total) stelle")
    }

    private func starImage(for index: Int) -> some View {
        let isFilled = index <= filled
        return Image(systemName: isFilled ? "star.fill" : "star")
            .font(.system(size: size, weight: .bold))
            .foregroundStyle(isFilled ? AnyShapeStyle(starGradient) : AnyShapeStyle(Color.white.opacity(0.25)))
            .scaleEffect(starScale(isFilled: isFilled))
            .opacity(isFilled || !animated ? 1 : 0.35)
            .animation(starAnimation(for: index), value: filled)
    }

    private func starScale(isFilled: Bool) -> CGFloat {
        if !animated { return 1 }
        return isFilled ? 1 : 0.6
    }

    private func starAnimation(for index: Int) -> Animation? {
        guard animated else { return nil }
        return .spring(response: 0.4, dampingFraction: 0.55).delay(Double(index) * 0.08)
    }

    private var starGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 1.0, green: 0.86, blue: 0.28),
                Color(red: 1.0, green: 0.62, blue: 0.12)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}
