import SwiftUI

/// Écran de résultat après soumission réussie : numéro de ticket,
/// rappel du délai réel de l'assistance Snapchat (2 heures).
struct ResultView: View {
    let result: TicketResult
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "flame.fill")
                .font(.system(size: 64))
                .foregroundColor(AppTheme.accent)
            Text("Demande envoyée")
                .font(.title.bold())
            if result.id != 0 {
                Text("Ticket n° \(result.id)")
                    .font(.headline)
                    .foregroundColor(.secondary)
            }
            VStack(spacing: 8) {
                Text("Snapchat a reçu la demande de restauration complète (toutes les informations pré-remplies + jeton de sécurité valide).")
                    .multilineTextAlignment(.center)
                Text("Réponse sur ton e-mail de contact sous environ 2 heures.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                Text("N'envoie pas d'autre demande avant d'avoir attendu au moins 2 heures.")
                    .font(.footnote)
                    .foregroundColor(.orange)
            }
            .padding(.horizontal, 24)
            Spacer()
            Button {
                onClose()
            } label: {
                Text("Terminé")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(AppTheme.accent)
                    .foregroundColor(.black)
                    .cornerRadius(14)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .background(Color(UIColor.systemBackground).ignoresSafeArea())
    }
}
