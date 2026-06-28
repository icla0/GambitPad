import SwiftUI
import ChessKit

struct PromotionPickerView: View {
    let game: ChessGame
    let color: Piece.Color

    private let kinds: [Piece.Kind] = [.queen, .rook, .bishop, .knight]

    var body: some View {
        VStack(spacing: 16) {
            Text("Promote to")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)

            HStack(spacing: 14) {
                ForEach(kinds, id: \.self) { kind in
                    Button {
                        game.completePromotion(to: kind)
                    } label: {
                        Image("\(color == .white ? "white" : "black")_\(kind.assetSuffix)")
                            .resizable().scaledToFit()
                            .frame(width: 64, height: 64)
                            .padding(8)
                            .background(Theme.lightSquare.opacity(0.18), in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(24)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Theme.panelStroke, lineWidth: 1))
        .shadow(color: .black.opacity(0.4), radius: 20, y: 8)
    }
}
