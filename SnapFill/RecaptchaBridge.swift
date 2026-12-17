import Foundation
import WebKit

/// Génère un token reCAPTCHA v3 VALIDE.
///
/// Connaissances intégrées :
/// - Le token ne peut être produit que par le JS reCAPTCHA dans un vrai
///   navigateur : on charge la VRAIE page Snapchat (origine help.snapchat.com
///   valide). Un HTML local (loadHTMLString → about:blank) produit un token
///   REFUSÉ par Snapchat (erreur v1.0.12).
/// - Le WKWebView doit être VISIBLE et dans la hiérarchie pendant
///   l'exécution (erreur v1.0.12 : WebView taille .zero hors hiérarchie).
///   Il est donc présenté dans une feuille plein écran que l'utilisateur voit.
/// - `grecaptcha.execute(sitekey, {action:'submit'})` renvoie le token via
///   le pont JS → natif ; on retente en cas d'échec avant d'abandonner.
@MainActor
final class TokenRunner: NSObject, ObservableObject {
    enum Phase: Equatable {
        case idle
        case loading          // la vraie page se charge
        case securing         // grecaptcha.execute en cours
        case done             // token prêt (voir `token`)
        case failed(String)   // raison en français
    }

    @Published private(set) var phase: Phase = .idle
    private(set) var token: String?

    private var webView: WKWebView?
    private var pollTimer: Timer?
    private var timeoutTimer: Timer?
    private var secondsElapsed = 0
    private var executeAttempts = 0

    /// Le WKWebView (même instance réutilisée d'une feuille à l'autre).
    func webViewInstance() -> WKWebView {
        if let webView = webView { return webView }
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        let handler = TokenMessageHandler { [weak self] message in
            self?.handleJSMessage(message)
        }
        config.userContentController.add(handler, name: "snapfill_recaptcha")
        let wv = WKWebView(frame: .zero, configuration: config)
        wv.navigationDelegate = self
        webView = wv
        return wv
    }

    /// Démarre la génération : charge la vraie page de formulaire.
    func start() {
        stopTimers()
        token = nil
        secondsElapsed = 0
        executeAttempts = 0
        phase = .loading

        let wv = webViewInstance()
        // Cookies de la session WebView (l'app n'y touche pas : la page doit
        // se comporter exactement comme pour un vrai visiteur).
        var req = URLRequest(url: AppConstants.formURL)
        req.cachePolicy = .reloadIgnoringLocalCacheData
        wv.load(req)

        timeoutTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.secondsElapsed += 1
            if self.secondsElapsed >= 45 {
                self.fail("Délai dépassé pendant la génération du jeton de sécurité. Vérifie ta connexion et réessaie.")
            }
        }
    }

    func cancel() {
        stopTimers()
        if phase != .done {
            phase = .idle
        }
    }

    private func stopTimers() {
        pollTimer?.invalidate()
        pollTimer = nil
        timeoutTimer?.invalidate()
        timeoutTimer = nil
    }

    private func fail(_ message: String) {
        stopTimers()
        phase = .failed(message)
    }

    // MARK: - Pont JS

    private func handleJSMessage(_ message: String) {
        guard phase != .done else { return }
        if message.hasPrefix("__ERROR__") {
            executeAttempts += 1
            if executeAttempts >= 4 {
                fail("reCAPTCHA n'a pas pu générer le jeton (\(message)). Réessaie dans un instant.")
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                    self?.executeGrecaptcha()
                }
            }
            return
        }
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.hasPrefix("__") else {
            executeAttempts += 1
            if executeAttempts >= 4 {
                fail("Jeton de sécurité vide — Snapchat refuserait le ticket. Réessaie.")
            }
            return
        }
        stopTimers()
        token = trimmed
        phase = .done
    }

    private func pollForGrecaptcha() {
        guard phase == .loading || phase == .securing else { return }
        let js = "(typeof grecaptcha !== 'undefined') && (typeof grecaptcha.execute === 'function')"
        webView?.evaluateJavaScript(js) { [weak self] result, _ in
            guard let self = self else { return }
            if (result as? Bool) == true {
                if self.phase == .loading { self.phase = .securing }
                self.executeGrecaptcha()
            } else if self.secondsElapsed < 45 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                    self.pollForGrecaptcha()
                }
            }
        }
    }

    private func executeGrecaptcha() {
        guard phase == .securing || phase == .loading else { return }
        let js = """
        (function() {
            try {
                grecaptcha.execute('\(AppConstants.recaptchaSiteKey)', {action: 'submit'}).then(function(t) {
                    window.webkit.messageHandlers.snapfill_recaptcha.postMessage(t);
                }).catch(function(e) {
                    window.webkit.messageHandlers.snapfill_recaptcha.postMessage('__ERROR__:' + (e && e.message ? e.message : 'execute a échoué'));
                });
            } catch(e) {
                window.webkit.messageHandlers.snapfill_recaptcha.postMessage('__ERROR__:' + (e && e.message ? e.message : 'exception'));
            }
        })();
        """
        webView?.evaluateJavaScript(js, completionHandler: nil)
    }
}

/// Réception du token posté par la page (pont JS → natif).
private final class TokenMessageHandler: NSObject, WKScriptMessageHandler {
    let onMessage: (String) -> Void
    init(onMessage: @escaping (String) -> Void) {
        self.onMessage = onMessage
    }
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? String else { return }
        DispatchQueue.main.async { self.onMessage(body) }
    }
}

extension TokenRunner: WKNavigationDelegate {
    nonisolated func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        DispatchQueue.main.async {
            self.pollForGrecaptcha()
        }
    }

    nonisolated func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        DispatchQueue.main.async {
            if self.phase == .loading {
                self.fail("Impossible de charger la page Snapchat. Vérifie ta connexion et réessaie.")
            }
        }
    }

    nonisolated func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        DispatchQueue.main.async {
            if self.phase == .loading {
                self.fail("Impossible de joindre help.snapchat.com. Vérifie ta connexion et réessaie.")
            }
        }
    }
}
