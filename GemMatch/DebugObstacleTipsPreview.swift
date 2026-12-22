#if DEBUG
import SwiftUI

/// Debug-only carousel of every obstacle tip overlay (Primordial + Mare d’Ombra).
struct DebugObstacleTipsPreview: View {
    @Environment(\.dismiss) private var dismiss
    @State private var page = 0

    private let pages: [(tip: ObstacleTipKind, theme: BoardTheme, label: String)] = [
        (.ice, .gems, "Primordial · Ghiaccio"),
        (.stone, .gems, "Primordial · Pietra"),
        (.chain, .gems, "Primordial · Catena"),
        (.ice, .marineRelics, "Mare d’Ombra · Schiuma"),
        (.stone, .marineRelics, "Mare d’Ombra · Corallo"),
        (.chain, .marineRelics, "Mare d’Ombra · Tentacolo"),
    ]

    var body: some View {
        ZStack(alignment: .top) {
            TabView(selection: $page) {
                ForEach(Array(pages.enumerated()), id: \.offset) { index, item in
                    ObstacleTipOverlay(tip: item.tip, theme: item.theme) {
                        advance(from: index)
                    }
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .ignoresSafeArea()

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("DEBUG · Tip ostacoli")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.7))
                    Text(pages[page].label)
                        .font(.system(size: 16, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                }
                Spacer()
                Button("Chiudi") { dismiss() }
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(.black.opacity(0.35), in: Capsule())
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
        }
        .preferredColorScheme(.dark)
    }

    private func advance(from index: Int) {
        let next = index + 1
        if next < pages.count {
            withAnimation { page = next }
        } else {
            dismiss()
        }
    }
}
#endif
