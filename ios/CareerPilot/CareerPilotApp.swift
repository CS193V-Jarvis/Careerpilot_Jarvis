import SwiftUI

// The app starts here. It loads the saved data (or the demo data the first time)
// and opens one window that shows ContentView.
@main
struct CareerPilotApp: App {
    @State private var store = CareerStore.loadSaved()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
        }
    }
}
