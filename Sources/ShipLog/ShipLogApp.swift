import SwiftUI

@main
struct ShipLogApp: App {
    @StateObject private var state = AppState()

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(state: state)
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "sparkles")
                if state.todayCommitCount > 0 {
                    Text("\(state.todayCommitCount)")
                        .monospacedDigit()
                }
            }
        }
        .menuBarExtraStyle(.window)
    }
}
