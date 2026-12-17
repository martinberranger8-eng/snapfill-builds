import SwiftUI

@main
struct SnapFillApp: App {
    @StateObject private var profileStore = ProfileStore.shared
    @StateObject private var friendsStore = FriendsStore.shared

    init() {
        DesignAppearance.apply()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(profileStore)
                .environmentObject(friendsStore)
                .preferredColorScheme(.dark)
                .accentColor(Design.flame)
        }
    }
}
