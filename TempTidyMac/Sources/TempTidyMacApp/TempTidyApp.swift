import SwiftUI

@main
struct AuroraCleanerApp: App {
    @StateObject private var viewModel = CleanerViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(viewModel)
                .frame(minWidth: 980, minHeight: 640)
        }
        .windowStyle(.automatic)
    }
}
