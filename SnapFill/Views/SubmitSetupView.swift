import SwiftUI

/// Préparation native : récap du pré-remplissage + les DEUX champs libres
/// (type de conversation, pseudo ami·e / groupe) puis ouverture du
/// formulaire Snapchat PRÉ-REMPLI (le site lui-même envoie la demande).
struct SubmitSetupView: View {
    @EnvironmentObject private var store: ProfileStore
    @EnvironmentObject private var friends: FriendsStore

    @State private var chatType: ChatType = .individual
    @State private var friendField = ""
    @State private var showWebForm = false
    @State private var errorMessage: String?
    @State private var ticketResult: TicketResult?

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 14) {
                    if let profile = store.activeProfile {
                        recapCard(profile)
                        typeCard
                        friendCard
                        openButton(profile)
                        notice
                    } else {
                        noProfile
                    }
                }
                .padding(16)
                .padding(.bottom, 30)
            }
        }
        .navigationTitle("Restaurer une flamme")
        .fullScreenCover(isPresented: $showWebForm) {
            if let profile = store.activeProfile {
                WebSubmitView(
                    profile: profile,
                    chatType: chatType,
                    friend: friendField.trimmingCharacters(in: .whitespacesAndNewlines)
                ) { result in
                    showWebForm = false
                    if let result = result {
                        friends.save(friendField.trimmingCharacters(in: .whitespacesAndNewlines))
                        // Laisse le plein écran du formulaire se fermer AVANT
                        // de présenter la confirmation (une seule présentation à la fois).
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                            ticketResult = result
                        }
                    }
                }
            }
        }
        .fullScreenCover(isPresented: Binding(
            get: { ticketResult != nil },
            set: { if !$0 { ticketResult = nil } }
        )) {
            if let result = ticketResult {
                ResultView(result: result) {
                    ticketResult = nil
                }
            }
        }
        .alert("Avant d'envoyer", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    // MARK: - Cartes

    private func recapCard(_ profile: Profile) -> some View {
        VStack(spacing: 10) {
            SectionLabel(text: "Pré-rempli depuis « \(profile.name) »")
            RecapRow(label: "E-mail de contact", value: profile.contactEmail)
            RecapRow(label: "Pseudo Snapchat", value: profile.username)
            RecapRow(label: "E-mail du compte", value: profile.accountEmail)
            RecapRow(label: "Numéro mobile", value: profile.mobile)
            RecapRow(label: "Description", value: profile.description.isEmpty ? "Rédigée automatiquement" : profile.description)
        }
        .card()
    }

    private var typeCard: some View {
        VStack(spacing: 10) {
            SectionLabel(text: "Type de conversation — champ libre")
            HStack(spacing: 10) {
                ForEach(ChatType.allCases, id: \.self) { type in
                    Button {
                        withAnimation(.easeOut(duration: 0.15)) { chatType = type }
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: type == .individual ? "person.fill" : "person.3.fill")
                                .font(.title3)
                            Text(type.label)
                                .font(.system(.caption, design: .rounded).weight(.bold))
                        }
                        .foregroundColor(chatType == type ? .black : Design.text)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(chatType == type ? AnyShapeStyle(Design.flame) : AnyShapeStyle(Design.bg.opacity(0.65)))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(chatType == type ? Color.clear : Design.hairline, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .card()
    }

    private var friendCard: some View {
        VStack(spacing: 10) {
            SectionLabel(text: chatType == .individual ? "Pseudo de l'ami·e — champ libre" : "Nom du groupe — champ libre")
            StyledTextField(
                placeholder: chatType == .individual ? "Pseudo de l'ami·e" : "Nom du groupe",
                value: $friendField,
                disableAutocorrect: true
            )
            if chatType == .individual && !friends.usernames.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Text("Enregistrés :")
                            .font(.system(.caption2))
                            .foregroundColor(Design.muted)
                        ForEach(friends.usernames.prefix(12), id: \.self) { username in
                            Chip(text: username) {
                                friendField = username
                            }
                        }
                    }
                }
            }
        }
        .card()
    }

    private func openButton(_ profile: Profile) -> some View {
        Button {
            openWebForm(profile: profile)
        } label: {
            Label("Ouvrir le formulaire pré-rempli", systemImage: "flame.fill")
                .font(.system(.headline, design: .rounded).weight(.bold))
        }
        .buttonStyle(FlameButtonStyle())
    }

    private var notice: some View {
        Text("Le formulaire officiel s'ouvre déjà rempli : vérifie, touche « Envoyer la demande » — c'est le site lui-même qui traite la demande, exactement comme une soumission manuelle.")
            .font(.system(.caption2))
            .foregroundColor(Design.muted)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12)
    }

    private var noProfile: some View {
        VStack(spacing: 14) {
            Image(systemName: "person.crop.circle.badge.exclamationmark")
                .font(.system(size: 44))
                .foregroundColor(Design.flame)
            Text("Aucun profil actif")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundColor(Design.text)
            NavigationLink(destination: ProfilesView()) {
                Text("Créer ton profil")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundColor(.black)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(Design.flame))
            }
            .buttonStyle(.plain)
        }
        .card()
        .padding(.top, 40)
    }

    // MARK: - Ouverture

    private func openWebForm(profile: Profile) {
        do {
            try ZendeskService.validate(profile: profile, friendUsername: chatType == .individual ? friendField : "x", groupName: chatType == .group ? friendField : "x")
        } catch {
            errorMessage = error.localizedDescription
            return
        }
        showWebForm = true
    }
}
