import SwiftUI

@main
struct JayJayApp: App {
    var body: some Scene {
        WindowGroup {
            // FIX: Changed ContentView() to DashboardView()
            // This tells the app to start with our main game screen.
            DashboardView()
        }
    }
}
