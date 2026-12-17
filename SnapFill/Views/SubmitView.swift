import SwiftUI

/// Écran d'envoi : récapitulatif du pré-remplissage (profil actif),
/// les SEULS champs libres (type de conversation + pseudo ami/groupe,
/// pré-remplissables depuis les pseudos enregistrés), puis orchestration :
/// jeton reCAPTCHA (vraie page, WebView visible) → soumission API Zendesk.
struct SubmitView: View {
    @EnvironmentObject private var store: ProfileStore
    @EnvironmentObject private var friends: FriendsStore

    @StateObject private var runner = TokenRunner()

    @State private var chatType: ChatType = .individual
    @State private var friendField = ""
    @State private var isSubmitting = false
    @State private var showTokenSheet = false
    @State private var errorMessage: String?
    @State private var showResult = false
    @State private var lastResult: TicketResult?

    var body: some View {
        Group {
            if let profile = store.activeProfile {
                content(profile: profile)
            } else {
                VStack(spacing: 16) {
                    Image(systemName: "person.crop.circle.badge.exclamationmark")
                        .font(.system(size: 48))
                        .foregroundColor(AppTheme.accent)
                    Text("Aucun profil actif")
                        .font(.headline)
                    Text("Crée un profil dans l'onglet Accueil : tout sera pré-rempli automatiquement.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
            }
        }
        .navigationTitle("Restaurer une flamme")
        .sheet(isPresented: $showTokenSheet, onDismiss: {
            if case .done = runner.phase { return }
            runner.cancel()
        }) {
            TokenSheetView(runner: runner)
        }
        .onChange(of: runner.phase) { phase in
            switch phase {
            case .done:
                showTokenSheet = false
                submitWithToken(runner.token ?? "")
            case .failed(let message):
                showTokenSheet = false
                errorMessage = message
            default:
                break
            }
        }
        .fullScreenCover(isPresented: $showResult) {
            if let result = lastResult {
                ResultView(result: result) {
                    showResult = false
                    lastResult = nil
                }
            }
        }
    }

    // MARK: - Contenu principal

    private func content(profile: Profile) -> some View {
        Form {
            Section(header: Text("PRÉ-REMPLI DEPUIS TON PROFIL « \(profile.name.uppercased()) »"), footer: Text("Modifiable dans le profil (Accueil › Changer ou ajouter un profil).")) {
                recapRow("E-mail de contact", profile.contactEmail)
                recapRow("Pseudo Snapchat", profile.username)
                recapRow("E-mail du compte", profile.accountEmail.isEmpty ? "—" : profile.accountEmail)
                recapRow("Numéro mobile", profile.mobile)
                recapRow("Description", profile.description.isEmpty ? "Rédigée automatiquement" : profile.description)
            }

            Section(header: Text("TYPE DE CONVERSATION")) {
                Picker("Type", selection: $chatType) {
                    ForEach(ChatType.allCases, id: \.self) { type in
                        Text(type.label).tag(type)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section(header: Text(chatType == .individual ? "NOM D'UTILISATEUR DE L'AMI·E" : "NOM DU GROUPE")) {
                TextField(chatType == .individual ? "Pseudo de l'ami·e" : "Nom du groupe", text: $friendField)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)
                if chatType == .individual && !friends.usernames.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            Text("Enregistrés :")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            ForEach(friends.usernames.prefix(8), id: \.self) { username in
                                Button {
                                    friendField = username
                                } label: {
                                    Text(username)
                                        .font(.caption)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(AppTheme.accent.opacity(0.18))
                                        .cornerRadius(12)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }

            Section {
                Button {
                    startSubmission()
                } label: {
                    HStack {
                        Spacer()
                        if isSubmitting || showTokenSheet {
                            ProgressView()
                                .padding(.trailing, 6)
                        }
                        Image(systemName: "flame.fill")
                        Text(isSubmitting ? "Envoi de la demande…" : "Envoyer la demande de restauration")
                            .font(.headline)
                        Spacer()
                    }
                    .padding(.vertical, 8)
                }
                .disabled(isSubmitting || showTokenSheet)
                .listRowBackground(AppTheme.accent.opacity(0.22))
            }

            Section(footer: Text("La demande est envoyée avec un jeton de sécurité généré sur la vraie page de l'assistance Snapchat : la flamme est réellement demandée. Réponse sur ton e-mail de contact sous environ 2 heures — n'envoie pas d'autre demande avant d'avoir attendu.")) {
                EmptyView()
            }
        }
    }

    private func recapRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(width: 130, alignment: .leading)
            Text(value)
                .font(.subheadline)
                .lineLimit(2)
        }
    }

    // MARK: - Orchestration

    private func startSubmission() {
        guard let profile = store.activeProfile else { return }
        do {
            try ZendeskService.validate(profile: profile, chatType: chatType, friendUsername: friendField, groupName: friendField)
        } catch {
            errorMessage = error.localizedDescription
            return
        }
        // Jeton reCAPTCHA : généré sur la vraie page (WebView visible).
        // SnapFill refuse d'envoyer sans jeton valide — Snapchat ignorerait le ticket.
        showTokenSheet = true
        runner.start()
    }

    private func submitWithToken(_ token: String) {
        guard let profile = store.activeProfile else { return }
        guard !token.isEmpty else {
            errorMessage = "Jeton de sécurité indisponible — l'envoi a été annulé pour éviter un ticket ignoré par Snapchat. Réessaie."
            return
        }
        isSubmitting = true
        let friend = chatType == .individual ? friendField : ""
        let group = chatType == .group ? friendField : ""
        Task {
            do {
                let result = try await ZendeskService.shared.submit(
                    profile: profile,
                    chatType: chatType,
                    friendUsername: friend,
                    groupName: group,
                    recaptchaToken: token
                )
                friends.save(friendField)
                lastResult = result
                showResult = true
            } catch {
                errorMessage = error.localizedDescription
            }
            isSubmitting = false
        }
    }
}
