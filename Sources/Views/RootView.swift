import SwiftUI

struct RootView: View {
    @State private var game = ChessGame()
    @State private var inGame = false

    var body: some View {
        Group {
            if inGame {
                GameView(game: game) {
                    withAnimation { inGame = false }
                }
                .transition(.opacity)
            } else {
                MenuView { mode, aiColor, skill in
                    game.startNew(mode: mode, aiColor: aiColor, aiSkill: skill)
                    withAnimation { inGame = true }
                }
                .transition(.opacity)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
#if DEBUG
            if CommandLine.arguments.contains("-demoAI") {
                game.demoAISetup()
                inGame = true
            } else if CommandLine.arguments.contains("-demo") {
                game.demoSetup()
                inGame = true
            }
#endif
        }
    }
}
