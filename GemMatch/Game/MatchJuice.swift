import SwiftUI

struct MatchBurstEvent: Identifiable, Equatable {
    let id: UUID
    let grid: GridPosition
    let color: Color
    let isSpecial: Bool

    init(grid: GridPosition, color: Color, isSpecial: Bool) {
        self.id = UUID()
        self.grid = grid
        self.color = color
        self.isSpecial = isSpecial
    }
}

struct MatchBurstView: View {
    let event: MatchBurstEvent
    let cell: CGFloat

    @State private var t: CGFloat = 0

    private var shardCount: Int { event.isSpecial ? 12 : 8 }

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.white.opacity(0.9),
                            event.color.opacity(0.55),
                            .clear
                        ],
                        center: .center,
                        startRadius: 1,
                        endRadius: cell * 0.55
                    )
                )
                .frame(width: cell, height: cell)
                .scaleEffect(0.35 + t * 1.55)
                .opacity(max(0, 1 - t * 1.35))
                .blendMode(.plusLighter)

            Circle()
                .stroke(event.color.opacity(0.85), lineWidth: 2)
                .frame(width: cell * 0.4, height: cell * 0.4)
                .scaleEffect(0.4 + t * 2.1)
                .opacity(max(0, 1 - t * 1.2))

            ForEach(0..<shardCount, id: \.self) { i in
                shard(index: i)
            }
        }
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.easeOut(duration: 0.42)) {
                t = 1
            }
        }
    }

    private func shard(index: Int) -> some View {
        let angle = (Double(index) / Double(shardCount)) * .pi * 2 + 0.31
        let dist = cell * (event.isSpecial ? 0.72 : 0.55)
        let size = cell * (index.isMultiple(of: 2) ? 0.16 : 0.11)
        return RoundedRectangle(cornerRadius: 1.2, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [.white, event.color, event.color.opacity(0.4)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .frame(width: size * 0.55, height: size)
            .rotationEffect(.radians(angle))
            .offset(
                x: t * dist * CGFloat(cos(angle)),
                y: t * dist * CGFloat(sin(angle))
            )
            .opacity(max(0, 1 - t * 1.15))
            .scaleEffect(1 - t * 0.35)
    }
}

struct ClearPopModifier: ViewModifier {
    let isClearing: Bool
    let flash: Color
    @State private var phase: Phase = .idle

    private enum Phase {
        case idle, pop, gone
    }

    func body(content: Content) -> some View {
        content
            .scaleEffect(scale)
            .opacity(phase == .gone ? 0 : 1)
            .overlay {
                if phase == .pop || phase == .gone {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(flash.opacity(phase == .pop ? 0.75 : 0.2))
                        .blendMode(.plusLighter)
                        .padding(2)
                }
            }
            .onChange(of: isClearing) { _, clearing in
                if clearing {
                    withAnimation(.easeOut(duration: 0.06)) {
                        phase = .pop
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.07) {
                        withAnimation(.easeIn(duration: 0.18)) {
                            phase = .gone
                        }
                    }
                } else {
                    phase = .idle
                }
            }
    }

    private var scale: CGFloat {
        switch phase {
        case .idle: return 1
        case .pop: return 1.22
        case .gone: return 0.12
        }
    }
}