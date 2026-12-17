import Foundation
import SwiftUI

/// Gère les profils et le profil actif.
///
/// Clés de stockage IDENTIQUES à la version 1.x : les profils créés par
/// l'utilisateur survivent à la mise à jour 2.0 (pas de perte de données).
@MainActor
final class ProfileStore: ObservableObject {
    static let shared = ProfileStore()

    @Published private(set) var profiles: [Profile] = []
    @Published var activeProfileID: UUID? {
        didSet { persistActive() }
    }

    private let storageKey = "snapfill.profiles.v1"
    private let activeKey = "snapfill.activeProfile.v1"

    private init() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([Profile].self, from: data),
           !decoded.isEmpty {
            profiles = decoded
        } else {
            profiles = [Profile(name: "Profil 1")]
            persistProfiles()
        }
        if let data = UserDefaults.standard.data(forKey: activeKey),
           let id = try? JSONDecoder().decode(UUID.self, from: data),
           profiles.contains(where: { $0.id == id }) {
            activeProfileID = id
        } else {
            activeProfileID = profiles.first?.id
        }
    }

    var activeProfile: Profile? {
        profiles.first { $0.id == activeProfileID }
    }

    func setActive(_ id: UUID) {
        guard profiles.contains(where: { $0.id == id }) else { return }
        activeProfileID = id
    }

    func add(_ profile: Profile) {
        profiles.append(profile)
        persistProfiles()
        activeProfileID = profile.id
    }

    func update(_ profile: Profile) {
        guard let i = profiles.firstIndex(where: { $0.id == profile.id }) else { return }
        profiles[i] = profile
        persistProfiles()
    }

    func delete(id: UUID) {
        profiles.removeAll { $0.id == id }
        if profiles.isEmpty {
            profiles = [Profile(name: "Profil 1")]
        }
        if activeProfileID == nil || profiles.first(where: { $0.id == activeProfileID }) == nil {
            activeProfileID = profiles.first?.id
        }
        persistProfiles()
    }

    private func persistProfiles() {
        if let data = try? JSONEncoder().encode(profiles) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func persistActive() {
        if let id = activeProfileID, let data = try? JSONEncoder().encode(id) {
            UserDefaults.standard.set(data, forKey: activeKey)
        }
    }
}
