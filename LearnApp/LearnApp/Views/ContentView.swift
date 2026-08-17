import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            FansClubView()
                .tabItem { Label("粉丝团信息", systemImage: "person.3.fill") }
            LiveView()
                .tabItem { Label("直播人气", systemImage: "dot.radiowaves.left.and.right") }
        }
    }
}
