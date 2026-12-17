import SwiftUI

/// Éditeur de profil — champs sombres maison.
struct ProfileEditorView: View {
    @EnvironmentObject private var store: ProfileStore
    @Environment(\.presentationMode) private var presentationMode

    let existing: Profile?

    @State private var name: String
    @State private var contactEmail: String
    @State private var username: String
    @State private var accountEmail: String
    @State private var mobile: String
    @State private var description: String
    @State private var errorMessage: String?

    init(profile: Profile) {
        existing = profile
        _name = State(initialValue: profile.name)
        _contactEmail = State(initialValue: profile.contactEmail)
        _username = State(initialValue: profile.username)
        _accountEmail = State(initialValue: profile.accountEmail)
        _mobile = State(initialValue: profile.mobile)
        _description = State(initialValue: profile.description)
    }

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 14) {
                    VStack(spacing: 10) {
                        SectionLabel(text: "Identité du profil")
                        StyledTextField(placeholder: "Nom du profil (ex. « Mon compte »)", value: $name)
                    }
                    .card()

                    VStack(spacing: 10) {
                        SectionLabel(text: "Pré-rempli dans le formulaire")
                        StyledTextField(placeholder: "E-mail de contact (réponse de Snapchat)", value: $contactEmail, keyboard: .emailAddress, disableAutocorrect: true)
                        StyledTextField(placeholder: "Pseudo Snapchat", value: $username, disableAutocorrect: true)
                        StyledTextField(placeholder: "E-mail associé au compte (optionnel)", value: $accountEmail, keyboard: .emailAddress, disableAutocorrect: true)
                        StyledTextField(placeholder: "Numéro mobile (ex. +33612345678)", value: $mobile, keyboard: .phonePad)
                    }
                    .card()

                    VStack(spacing: 10) {
                        SectionLabel(text: "Description du ticket")
                        StyledTextField(placeholder: "Message (vide = rédigé par SnapFill)", value: $description)
                        Text("Laisser vide : SnapFill rédige automatiquement un message clair en français.")
                            .font(.system(.caption2))
                            .foregroundColor(Design.muted)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .card()
                }
                .padding(16)
            }
        }
        .navigationTitle(existing == nil ? "Nouveau profil" : "Modifier le profil")
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Annuler") { presentationMode.wrappedValue.dismiss() }
                    .foregroundColor(Design.muted)
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Enregistrer") { save() }
                    .foregroundColor(Design.flame)
                    .font(.system(.body, design: .rounded).weight(.bold))
            }
        }
        .alert("Impossible d'enregistrer", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func save() {
        let trimmedEmail = contactEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedEmail.isEmpty && !ZendeskService.isValidEmail(trimmedEmail) {
            errorMessage = "« \(trimmedEmail) » n'est pas une adresse e-mail valide."
            return
        }
        var updated = existing ?? Profile()
        updated.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.contactEmail = trimmedEmail
        updated.username = username.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.accountEmail = accountEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.mobile = mobile.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.description = description.trimmingCharacters(in: .whitespacesAndNewlines)
        if updated.name.isEmpty {
            updated.name = "Profil"
        }
        if existing == nil {
            store.add(updated)
        } else {
            store.update(updated)
        }
        presentationMode.wrappedValue.dismiss()
    }
}
