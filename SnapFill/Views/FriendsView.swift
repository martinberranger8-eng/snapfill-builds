import SwiftUI

/// Pseudos d'amis enregistrés — style maison.
struct FriendsView: View {
    @EnvironmentObject private var friends: FriendsStore
    @State private var newFriend = ""

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 14) {
                    VStack(spacing: 10) {
                        SectionLabel(text: "Ajouter un pseudo")
                        HStack(spacing: 10) {
                            StyledTextField(placeholder: "Nom d'utilisateur de l'ami·e", value: $newFriend, disableAutocorrect: true)
                            Button {
                                friends.save(newFriend)
                                newFriend = ""
                            } label: {
                                Image(systemName: "plus.circle.fill")
                                    .font(.title2)
                                    .foregroundColor(newFriend.trimmingCharacters(in: .whitespaces).isEmpty ? Design.muted : Design.flame)
                            }
                            .disabled(newFriend.trimmingCharacters(in: .whitespaces).isEmpty)
                        }
                    }
                    .card()

                    VStack(spacing: 10) {
                        SectionLabel(text: "Enregistrés — pré-remplissent le champ ami")
                        if friends.usernames.isEmpty {
                            Text("Aucun pseudo enregistré pour l'instant.")
                                .font(.system(.subheadline))
                                .foregroundColor(Design.muted)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(.vertical, 8)
                        } else {
                            ForEach(friends.usernames, id: \.self) { username in
                                HStack {
                                    Image(systemName: "text.person")
                                        .foregroundColor(Design.muted)
                                        .font(.subheadline)
                                    Text(username)
                                        .font(.system(.body, design: .rounded).weight(.semibold))
                                        .foregroundColor(Design.text)
                                    Spacer()
                                    Button {
                                        friends.remove(username)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.subheadline)
                                            .foregroundColor(Design.danger)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                    .card()

                    if !friends.usernames.isEmpty {
                        Text("Maintiens un pseudo pour le supprimer (mode édition) ou glisse vers la gauche.")
                            .font(.system(.caption2))
                            .foregroundColor(Design.muted)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(16)
            }
        }
        .navigationTitle("Amis enregistrés")
    }
}
