import SwiftUI

/// Écran principal : profil actif (tout ce qui sera pré-rempli),
/// amis enregistrés et lancement de la restauration.
struct HomeView: View {
    @EnvironmentObject private var store: ProfileStore
    @EnvironmentObject private var friends: FriendsStore

    var body: some View {
        Form {
            if let profile = store.activeProfile {
                Section(header: Text("PROFIL ACTIF — pré-rempli automatiquement")) {
                    NavigationLink(destination: ProfileEditorView(profile: profile)) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(profile.name.isEmpty ? "Profil" : profile.name)
                                .font(.headline)
                                .foregroundColor(AppTheme.accent)
                            summaryRow("E-mail de contact", profile.contactEmail)
                            summaryRow("Pseudo Snapchat", profile.username)
                            summaryRow("E-mail du compte", profile.accountEmail)
                            summaryRow("Numéro mobile", profile.mobile)
                            summaryRow("Description", profile.description)
                        }
                        .padding(.vertical, 2)
                    }
                    NavigationLink(destination: ProfilesView()) {
                        Label("Changer ou ajouter un profil", systemImage: "person.2")
                    }
                }
            } else {
                Section(header: Text("PROFIL")) {
                    NavigationLink(destination: ProfilesView()) {
                        Label("Créer ton profil (pré-remplissage)", systemImage: "person.badge.plus")
                    }
                }
            }

            Section(header: Text("AMIS ENREGISTRÉS")) {
                NavigationLink(destination: FriendsView()) {
                    HStack {
                        Label("Pseudos enregistrés", systemImage: "text.person")
                        Spacer()
                        Text("\(friends.usernames.count)")
                            .foregroundColor(.secondary)
                    }
                }
            }

            Section(header: Text("RESTAURATION")) {
                NavigationLink(destination: SubmitView()) {
                    HStack(spacing: 12) {
                        Image(systemName: "flame.fill")
                            .font(.title2)
                            .foregroundColor(AppTheme.accent)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Restaurer une Snapflamme")
                                .font(.headline)
                            Text("Tout est pré-rempli — tu choisis juste l'ami·e ou le groupe")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }

            Section(footer: Text("SnapFill envoie la demande via l'API de l'assistance Snapchat avec un jeton de sécurité valide : la flamme est réellement demandée, sans saisie manuelle.")) {
                EmptyView()
            }
        }
        .navigationTitle("SnapFill")
    }

    @ViewBuilder
    private func summaryRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(width: 130, alignment: .leading)
            Text(value.isEmpty ? "—" : value)
                .font(.subheadline)
                .lineLimit(1)
        }
    }
}
