import SwiftUI

/// Accueil — la flamme et son carburant : tout ce qui sera pré-rempli.
struct HomeView: View {
    @EnvironmentObject private var store: ProfileStore
    @EnvironmentObject private var friends: FriendsStore

    private var fuel: CGFloat {
        guard let p = store.activeProfile else { return 0 }
        let filled = [p.contactEmail, p.username, p.accountEmail, p.mobile, p.description]
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .count
        // mobile est requis, contactEmail requis : les 5 comptent.
        return CGFloat(filled) / 5.0
    }

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 14) {
                    heroCard
                    profileCard
                    friendsCard
                    submitCard
                    footer
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
        }
        .navigationTitle("SnapFill")
    }

    // MARK: - SIGNATURE : la flamme alimentée par le profil

    private var heroCard: some View {
        VStack(spacing: 6) {
            FlameGauge(fuel: fuel)
                .padding(.top, 4)
            Text(fuel >= 1 ? "Prêt à brûler" : (fuel > 0 ? "Carburant : \(Int(fuel * 100)) %" : "Profil vide"))
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundColor(fuel >= 1 ? Design.flame : Design.text)
            Text(fuel >= 1
                 ? "Ton profil pré-remplit tout le formulaire — restaure une flamme en deux touches."
                 : "Complète ton profil pour que la demande parte entièrement pré-remplie.")
                .font(.system(.footnote))
                .foregroundColor(Design.muted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)
        }
        .frame(maxWidth: .infinity)
        .card()
        .padding(.top, 4)
    }

    private var profileCard: some View {
        VStack(spacing: 12) {
            SectionLabel(text: "Profil actif — pré-rempli automatiquement")
            if let p = store.activeProfile {
                NavigationLink(destination: ProfileEditorView(profile: p)) {
                    VStack(spacing: 8) {
                        HStack {
                            Text(p.name.isEmpty ? "Profil" : p.name)
                                .font(.system(.body, design: .rounded).weight(.bold))
                                .foregroundColor(Design.text)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.bold))
                                .foregroundColor(Design.muted)
                        }
                        Divider().overlay(Design.hairline)
                        RecapRow(label: "E-mail de contact", value: p.contactEmail)
                        RecapRow(label: "Pseudo Snapchat", value: p.username)
                        RecapRow(label: "E-mail du compte", value: p.accountEmail)
                        RecapRow(label: "Numéro mobile", value: p.mobile)
                        RecapRow(label: "Description", value: p.description)
                    }
                }
                .buttonStyle(.plain)
            }
            NavigationLink(destination: ProfilesView()) {
                HStack(spacing: 10) {
                    Image(systemName: "person.2.fill")
                        .font(.subheadline)
                        .foregroundColor(Design.flame)
                    Text("Changer ou ajouter un profil")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundColor(Design.text)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .foregroundColor(Design.muted)
                }
            }
            .buttonStyle(.plain)
        }
        .card()
    }

    private var friendsCard: some View {
        VStack(spacing: 12) {
            SectionLabel(text: "Amis enregistrés")
            NavigationLink(destination: FriendsView()) {
                HStack(spacing: 10) {
                    Image(systemName: "text.person.fill")
                        .font(.subheadline)
                        .foregroundColor(Design.flame)
                    Text("Pseudos enregistrés")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundColor(Design.text)
                    Spacer()
                    Text("\(friends.usernames.count)")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundColor(Design.flame)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .foregroundColor(Design.muted)
                }
            }
            .buttonStyle(.plain)
            if !friends.usernames.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(friends.usernames.prefix(10), id: \.self) { name in
                            Chip(text: name)
                        }
                    }
                }
            }
        }
        .card()
    }

    private var submitCard: some View {
        VStack(spacing: 12) {
            SectionLabel(text: "Restauration")
            NavigationLink(destination: SubmitSetupView()) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 12) {
                        Image(systemName: "flame.fill")
                            .font(.title2)
                            .foregroundStyle(
                                LinearGradient(colors: [Design.flame, Design.ember],
                                               startPoint: .top, endPoint: .bottom)
                            )
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Restaurer une Snapflamme")
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundColor(Design.text)
                            Text("Le vrai formulaire Snapchat, pré-rempli de bout en bout")
                                .font(.system(.caption))
                                .foregroundColor(Design.muted)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.bold))
                            .foregroundColor(Design.muted)
                    }
                }
            }
            .buttonStyle(.plain)
        }
        .card(true)
    }

    private var footer: some View {
        Text("La demande part comme depuis le site : le formulaire officiel de l'assistance Snapchat se remplit tout seul et s'envoie avec son propre jeton de sécurité. Réponse sur ton e-mail de contact sous environ 2 heures.")
            .font(.system(.caption2))
            .foregroundColor(Design.muted)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12)
    }
}
