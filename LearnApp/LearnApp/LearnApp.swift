import SwiftUI
import SwiftData

@main
struct LearnApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [StreamerForFansClub.self,
                              StreamerForLive.self,
                              HistoryForFansClub.self])
    }
}
