import Foundation
import SwiftUI

/// Liste des pseudos d'amis enregistrés — pré-remplit le champ
/// « Nom d'utilisateur de l'ami » au moment de l'envoi.
/// Clé de stockage identique à la 1.x (migration sans perte).
@MainActor
final class FriendsStore: ObservableObject {
    static let shared = FriendsStore()

    @Published var usernames: [String] {
        didSet {
            UserDefaults.standard.set(usernames, forKey: Self.storageKey)
        }
    }

    private static let storageKey = "snapfill.savedUsernames"

    private init() {
        usernames = UserDefaults.standard.stringArray(forKey: Self.storageKey) ?? []
    }

    func save(_ username: String) {
        let trimmed = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !usernames.contains(trimmed) else { return }
        usernames.append(trimmed)
    }

    func remove(_ username: String) {
        usernames.removeAll { $0 == username }
    }
}
