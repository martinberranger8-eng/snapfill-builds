import SwiftUI

/// Liste des profils : créer, éditer, supprimer, choisir le profil actif.
struct ProfilesView: View {
    @EnvironmentObject private var store: ProfileStore
    @State private var editingProfile: Profile?

    var body: some View {
        Form {
            Section(footer: Text("Le profil actif pré-remplit automatiquement tous les champs du formulaire.")) {
                ForEach(store.profiles) { profile in
                    Button {
                        store.setActive(profile.id)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(profile.name.isEmpty ? "Profil" : profile.name)
                                    .foregroundColor(.primary)
                                Text(profile.username.isEmpty ? profile.contactEmail : profile.username)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            if store.activeProfileID == profile.id {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(AppTheme.accent)
                            }
                        }
                    }
                    .background(
                        NavigationLink("", destination: ProfileEditorView(profile: profile))
                            .opacity(0)
                    )
                }
                .onDelete(perform: delete)
            }
        }
        .navigationTitle("Profils")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    editingProfile = Profile(name: "Profil \(store.profiles.count + 1)")
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .background(navigationToEditor)
    }

    private var navigationToEditor: some View {
        Group {
            if let editing = editingProfile {
                NavigationLink(
                    destination: ProfileEditorView(profile: editing),
                    isActive: Binding(get: { editingProfile != nil }, set: { if !$0 { editingProfile = nil } })
                ) { EmptyView() }
                .hidden()
            } else {
                EmptyView()
            }
        }
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            store.delete(id: store.profiles[index].id)
        }
    }
}
