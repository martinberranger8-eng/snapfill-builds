import SwiftUI

/// Gestion des pseudos d'amis enregistrés (pré-remplissage du champ ami).
struct FriendsView: View {
    @EnvironmentObject private var friends: FriendsStore
    @State private var newFriend = ""

    var body: some View {
        Form {
            Section(header: Text("AJOUTER UN PSEUDO")) {
                HStack {
                    TextField("Nom d'utilisateur de l'ami·e", text: $newFriend)
                        .textInputAutocapitalization(.never)
                        .disableAutocorrection(true)
                    Button {
                        friends.save(newFriend)
                        newFriend = ""
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundColor(AppTheme.accent)
                    }
                    .disabled(newFriend.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            Section(header: Text("ENREGISTRÉS"), footer: Text("Ces pseudos pré-remplissent le champ « Nom d'utilisateur de l'ami » au moment de la restauration.")) {
                if friends.usernames.isEmpty {
                    Text("Aucun pseudo enregistré pour l'instant.")
                        .foregroundColor(.secondary)
                } else {
                    ForEach(friends.usernames, id: \.self) { username in
                        Text(username)
                    }
                    .onDelete(perform: delete)
                }
            }
        }
        .navigationTitle("Amis enregistrés")
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            friends.remove(friends.usernames[index])
        }
    }
}
