import SwiftUI

/// Confirmation « comme avec le site » : le formulaire officiel a créé le ticket.
struct ResultView: View {
    let result: TicketResult
    let onClose: () -> Void

    var body: some View {
        ZStack {
            ScreenBackground()
            VStack(spacing: 18) {
                Spacer()
                FlameGauge(fuel: 1)
                Text("Demande envoyée")
                    .font(.system(.title, design: .rounded).weight(.bold))
                    .foregroundColor(Design.text)
                if result.id != 0 {
                    Text("Ticket n° \(result.id)")
                        .font(.system(.headline, design: .rounded).weight(.semibold))
                        .foregroundColor(Design.flame)
                }
                VStack(spacing: 8) {
                    Text("Le formulaire officiel de l'assistance Snapchat a envoyé la demande avec toutes tes informations pré-remplies et son propre jeton de sécurité — exactement comme une soumission sur le site.")
                        .multilineTextAlignment(.center)
                        .foregroundColor(Design.text)
                    Text("Réponse sur ton e-mail de contact sous environ 2 heures. N'envoie pas d'autre demande avant d'avoir attendu.")
                        .font(.system(.footnote))
                        .foregroundColor(Design.muted)
                }
                .padding(.horizontal, 26)
                Spacer()
                Button {
                    onClose()
                } label: {
                    Text("Terminé")
                }
                .buttonStyle(FlameButtonStyle())
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
    }
}
