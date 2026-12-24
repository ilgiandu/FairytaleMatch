import SwiftUI

struct ShopView: View {
    @Bindable var progress: LevelProgressStore
    @Bindable var store: StoreKitService
    let onBack: () -> Void

    @State private var toast: String?

    var body: some View {
        GeometryReader { geo in
            let canvas = DuoCanvas.resolve(in: geo)
            Group {
                if let fold = canvas.fold {
                    foldBody(fold: fold)
                } else {
                    VStack(spacing: 0) {
                        header
                            .padding(.horizontal, canvas.isRegularWidth ? 28 : 20)
                            .padding(.top, 8)
                            .padding(.bottom, 16)

                        ScrollView {
                            VStack(alignment: .leading, spacing: 22) {
                                Text(L10n.tr("shop.intro"))
                                    .font(.system(size: 14, weight: .medium, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.65))

                                iapSection(wide: canvas.isRegularWidth)
                            }
                            .padding(.horizontal, canvas.isRegularWidth ? 28 : 20)
                            .padding(.bottom, 28)
                        }
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .task {
            if store.products.isEmpty {
                await store.loadProducts()
            }
        }
        .overlay(alignment: .bottom) {
            if let toast {
                Text(toast)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.black.opacity(0.7), in: Capsule())
                    .padding(.bottom, 28)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    private func foldBody(fold: DuoFoldPanes) -> some View {
        let products = Array(IAPProductID.allCases)
        let splitIndex = fold.axis == .vertical ? 3 : 2
        let firstProducts = Array(products.prefix(splitIndex))
        let secondProducts = Array(products.dropFirst(splitIndex))
        return DuoPaneSplit(fold: fold) {
            VStack(spacing: 0) {
                header
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 10)
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Text(L10n.tr("shop.intro"))
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.65))
                        ForEach(firstProducts) { productID in
                            iapCard(for: productID)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                }
            }
        } second: {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(secondProducts) { productID in
                        iapCard(for: productID)
                    }
                    if let error = store.lastErrorMessage, store.products.isEmpty {
                        Text(error)
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(.orange.opacity(0.9))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, fold.axis == .vertical ? 18 : 12)
                .padding(.bottom, 16)
            }
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.white.opacity(0.12), in: Circle())
            }
            .buttonStyle(PressedButtonStyle())

            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.tr("shop.title"))
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                Text(L10n.tr("shop.subtitle"))
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.6))
            }

            Spacer()
        }
    }

    private func iapSection(wide: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.tr("shop.iap.section"))
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.55))
                .padding(.horizontal, 4)

            if store.isLoading && store.products.isEmpty {
                ProgressView()
                    .tint(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
            } else if wide {
                LazyVGrid(
                    columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)],
                    spacing: 16
                ) {
                    ForEach(IAPProductID.allCases) { productID in
                        iapCard(for: productID)
                    }
                }
            } else {
                ForEach(IAPProductID.allCases) { productID in
                    iapCard(for: productID)
                }
            }

            if let error = store.lastErrorMessage, store.products.isEmpty {
                Text(error)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.orange.opacity(0.9))
            }
        }
    }

    private func iapCard(for productID: IAPProductID) -> some View {
        let loadedPrice = store.displayPrice(for: productID)
        let isAvailable = loadedPrice != nil
        let price = loadedPrice ?? L10n.tr("shop.unavailable")
        let busy = store.purchaseInFlightID == productID.rawValue

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(.white.opacity(0.1))
                        .frame(width: 52, height: 52)
                    Image(systemName: iapIcon(for: productID))
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(
                            LinearGradient(colors: [.yellow, .orange], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.tr("iap.\(productID.rawValue).title"))
                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                    Text(L10n.tr("iap.\(productID.rawValue).detail"))
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.65))
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)
            }

            Button {
                Task {
                    let ok = await store.purchase(productID, progress: progress)
                    if ok {
                        showToast(L10n.tr("iap.success"))
                        GameFeedback.win()
                    } else if store.lastErrorMessage != nil {
                        showToast(store.lastErrorMessage ?? L10n.tr("iap.error.generic"))
                        GameFeedback.invalidMove()
                    }
                }
            } label: {
                HStack {
                    if busy {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Text(L10n.tr("shop.buy"))
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                    }
                    Spacer()
                    Text(price)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    LinearGradient(colors: [.yellow.opacity(0.85), .orange], startPoint: .leading, endPoint: .trailing),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
            }
            .buttonStyle(.plain)
            .disabled(!isAvailable || busy || store.purchaseInFlightID != nil)
            .opacity(isAvailable ? 1 : 0.45)
        }
        .padding(16)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(.yellow.opacity(0.2), lineWidth: 1)
        }
    }

    private func iapIcon(for id: IAPProductID) -> String {
        switch id {
        case .livesPack3: return "heart.fill"
        case .boosterMoves: return BoosterKind.extraMoves.icon
        case .boosterBombs: return BoosterKind.bombPack.icon
        case .boosterColor: return BoosterKind.colorBlast.icon
        case .starterPack: return "star.circle.fill"
        }
    }

    private func showToast(_ text: String) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            toast = text
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            withAnimation(.easeOut(duration: 0.2)) {
                if toast == text { toast = nil }
            }
        }
    }
}
