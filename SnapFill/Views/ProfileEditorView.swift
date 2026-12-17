import SwiftUI

/// Éditeur d'un profil : TOUTES les valeurs pré-remplies du formulaire.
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
        Form {
            Section(header: Text("IDENTITÉ DU PROFIL")) {
                TextField("Nom du profil (ex. « Mon compte »)", text: $name)
            }
            Section(header: Text("PRÉ-REMPPLI DANS LE FORMULAIRE")) {
                TextField("Ton e-mail de contact (réponse de Snapchat)", text: $contactEmail)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)
                TextField("Ton pseudo Snapchat", text: $username)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)
                TextField("E-mail associé au compte (optionnel)", text: $accountEmail)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)
                TextField("Numéro mobile (avec indicatif, ex. +33612345678)", text: $mobile)
                    .keyboardType(.phonePad)
            }
            Section(header: Text("DESCRIPTION DU TICKET"), footer: Text("Laisser vide : SnapFill rédige automatiquement un message clair en français.")) {
                TextField("Message (pré-rempli)", text: $description)
                    .textInputAutocapitalization(.sentences)
            }
        }
        .navigationTitle(existing == nil ? "Nouveau profil" : "Modifier le profil")
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Annuler") { presentationMode.wrappedValue.dismiss() }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Enregistrer") { save() }
                    .font(.body.bold())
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
