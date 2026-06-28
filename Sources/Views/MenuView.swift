import SwiftUI
import ChessKit

struct MenuView: View {
    /// 回调:用选定配置开始游戏
    let onStart: (ChessGame.Mode, Piece.Color, Int) -> Void

    @State private var mode: ChessGame.Mode = .twoPlayer
    @State private var humanColor: Piece.Color = .white
    @State private var difficulty: Int = 2   // 0..4 档

    private let difficultyNames = ["Beginner", "Easy", "Intermediate", "Hard", "Master"]
    private let difficultySkills = [1, 4, 8, 13, 20]

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 28) {
                VStack(spacing: 8) {
                    Image("white_king").resizable().scaledToFit().frame(height: 90)
                        .shadow(color: .black.opacity(0.4), radius: 8, y: 4)
                    Text("GambitPad")
                        .font(.system(size: 44, weight: .heavy, design: .serif))
                        .foregroundStyle(Theme.textPrimary)
                    Text("iPad Chess")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(Theme.textMuted)
                }

                VStack(spacing: 18) {
                    // 模式
                    pickerCard(title: "Game Mode") {
                        Picker("", selection: $mode) {
                            Text("Local 2-Player").tag(ChessGame.Mode.twoPlayer)
                            Text("vs Computer").tag(ChessGame.Mode.vsAI)
                        }
                        .pickerStyle(.segmented)
                    }

                    if mode == .vsAI {
                        pickerCard(title: "You Play") {
                            Picker("", selection: $humanColor) {
                                Text("White (first)").tag(Piece.Color.white)
                                Text("Black (second)").tag(Piece.Color.black)
                            }
                            .pickerStyle(.segmented)
                        }

                        pickerCard(title: "Difficulty · \(difficultyNames[difficulty])") {
                            Picker("", selection: $difficulty) {
                                ForEach(0..<difficultyNames.count, id: \.self) { i in
                                    Text(difficultyNames[i]).tag(i)
                                }
                            }
                            .pickerStyle(.segmented)
                        }
                    }
                }
                .frame(maxWidth: 520)

                Button {
                    let aiColor: Piece.Color = (humanColor == .white) ? .black : .white
                    onStart(mode, aiColor, difficultySkills[difficulty])
                } label: {
                    Text("Start Game")
                        .font(.system(size: 20, weight: .bold))
                        .frame(maxWidth: 320)
                        .padding(.vertical, 16)
                        .background(Theme.accent, in: RoundedRectangle(cornerRadius: 16))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .shadow(color: Theme.accent.opacity(0.5), radius: 14, y: 6)
            }
            .padding(40)
        }
    }

    @ViewBuilder
    private func pickerCard(title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.textMuted)
            content()
        }
        .padding(16)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.panelStroke, lineWidth: 1))
    }
}
