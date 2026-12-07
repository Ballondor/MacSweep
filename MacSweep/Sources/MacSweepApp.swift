import SwiftUI

@main
struct MacSweepApp: App {
    @StateObject private var scanner = StorageScanner()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(scanner)
                .frame(minWidth: 800, minHeight: 560)
        }
        .windowStyle(.titleBar)
        .defaultSize(width: 960, height: 640)
    }
}
