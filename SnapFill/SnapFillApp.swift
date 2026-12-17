import SwiftUI

@main
struct SnapFillApp: App {
    @StateObject private var profileStore = ProfileStore.shared
    @StateObject private var friendsStore = FriendsStore.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(profileStore)
                .environmentObject(friendsStore)
                .accentColor(AppTheme.accent)
        }
    }
}
