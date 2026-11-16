import SwiftUI

// The app's first screen. For now it's the Dashboard; the tab bar comes later.
struct ContentView: View {
    var body: some View {
        NavigationStack {
            DashboardView()
        }
    }
}

#Preview {
    ContentView()
}
