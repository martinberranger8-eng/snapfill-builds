import SwiftUI
import WebKit

/// Feuille VISIBLE pendant la génération du jeton reCAPTCHA :
/// elle affiche la vraie page de l'assistance Snapchat dans un WKWebView
/// réel (origine valide obligatoire). Une WebView invisible ou sur un
/// HTML local produirait un token refusé par Snapchat.
struct TokenSheetView: View {
    @ObservedObject var runner: TokenRunner
    @Environment(\.presentationMode) private var presentationMode

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                switch runner.phase {
                case .loading:
                    ProgressView()
                    Text("Chargement de la page Snapchat…")
                        .font(.footnote)
                case .securing:
                    ProgressView()
                    Text("Génération du jeton de sécurité…")
                        .font(.footnote)
                case .done:
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(AppTheme.accent)
                    Text("Jeton prêt")
                        .font(.footnote)
                case .failed, .idle:
                    EmptyView()
                }
                Spacer()
                Button("Annuler") {
                    runner.cancel()
                    presentationMode.wrappedValue.dismiss()
                }
            }
            .padding(.horizontal, 16)
            .frame(height: 44)
            .background(Color(UIColor.secondarySystemBackground))

            TokenWebView(runner: runner)
        }
        .background(Color(UIColor.systemBackground).ignoresSafeArea())
    }
}

struct TokenWebView: UIViewRepresentable {
    let runner: TokenRunner

    func makeUIView(context: Context) -> WKWebView {
        runner.webViewInstance()
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
