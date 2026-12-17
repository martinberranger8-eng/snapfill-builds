import SwiftUI
import WebKit

/// LE flux « comme avec le site » : la VRAIE page de demande Snapchat
/// s'ouvre dans une WebView VISIBLE, l'app y pré-remplit TOUS les champs du
/// profil (e-mail, nom, pseudo, e-mail du compte, mobile, description,
/// type de conversation, ami·e/groupe). L'envoi est fait par le formulaire
/// DU SITE (bouton « Envoyer » / bouton natif qui déclenche la soumission
/// de la page) — donc avec le jeton reCAPTCHA du site lui-même, la seule
/// voie dont la restauration est prouvée.
struct WebSubmitView: View {
    let profile: Profile
    let chatType: ChatType
    let friend: String
    let onDone: (TicketResult?) -> Void

    @State private var status: FillStatus = .preparing
    @State private var webURL: URL?

    enum FillStatus: Equatable {
        case preparing
        case filling(Int)
        case filled(Int)
        case failed(String)

        var label: String {
            switch self {
            case .preparing: return "Chargement du formulaire…"
            case .filling(let n): return "Pré-remplissage… \(n) champ(s)"
            case .filled(let n): return "Pré-rempli ✓ \(n) champ(s)"
            case .failed(let m): return m
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            WebViewPrefill(
                profile: profile,
                chatType: chatType,
                friend: friend,
                status: $status,
                onDone: onDone
            )
            .frame(maxHeight: .infinity)
            bottomCTA
        }
        .background(Design.bg.ignoresSafeArea())
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            Button {
                onDone(nil)
            } label: {
                Text("Fermer")
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundColor(Design.muted)
            }
            Spacer()
            switch status {
            case .preparing, .filling:
                ProgressView().tint(Design.flame)
            case .filled:
                Image(systemName: "checkmark.seal.fill")
                    .foregroundColor(Design.ok)
            case .failed:
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(Design.danger)
            }
            Text(status.label)
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .foregroundColor(status.isFilled ? Design.ok : Design.text)
                .lineLimit(1)
        }
        .padding(.horizontal, 14)
        .frame(height: 46)
        .background(Design.surface)
        .overlay(Divider().overlay(Design.hairline), alignment: .bottom)
    }

    private var bottomCTA: some View {
        VStack(spacing: 8) {
            Button {
                NotificationCenter.default.post(name: .snapfillSubmitPage, object: nil)
            } label: {
                Label("Envoyer la demande", systemImage: "paperplane.fill")
            }
            .buttonStyle(FlameButtonStyle())
            Text("La demande part via le formulaire officiel — son propre jeton de sécurité est appliqué par le site.")
                .font(.system(.caption2))
                .foregroundColor(Design.muted)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 14)
        .background(Design.surface)
        .overlay(Divider().overlay(Design.hairline), alignment: .top)
    }
}

extension WebSubmitView.FillStatus {
    var isFilled: Bool {
        if case .filled = self { return true }
        return false
    }
}

extension Notification.Name {
    static let snapfillSubmitPage = Notification.Name("snapfill.submitPage")
}

// MARK: - WebView + moteur de pré-remplissage

struct WebViewPrefill: UIViewRepresentable {
    let profile: Profile
    let chatType: ChatType
    let friend: String
    @Binding var status: WebSubmitView.FillStatus
    let onDone: (TicketResult?) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.userContentController.add(context.coordinator, name: "snapfill_fill")
        let wv = WKWebView(frame: .zero, configuration: config)
        wv.navigationDelegate = context.coordinator
        wv.allowsBackForwardNavigationGestures = true
        context.coordinator.webView = wv
        NotificationCenter.default.addObserver(
            context.coordinator,
            selector: #selector(Coordinator.submitPage),
            name: .snapfillSubmitPage, object: nil
        )
        var req = URLRequest(url: AppConstants.formURL)
        req.cachePolicy = .reloadIgnoringLocalCacheData
        wv.load(req)
        return wv
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        private var parent: WebViewPrefill
        weak var webView: WKWebView?
        private var latestFillCount = 0

        init(_ parent: WebViewPrefill) {
            self.parent = parent
        }

        // MARK: pont JS → natif

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "snapfill_fill", let body = message.body as? String,
                  let data = body.data(using: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
            let count = (json["count"] as? Int) ?? latestFillCount
            latestFillCount = count
            DispatchQueue.main.async {
                if self.parent.status != .filled(count) {
                    self.parent.status = count > 0 ? .filled(count) : .filling(count)
                }
            }
        }

        // MARK: navigation

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                self?.injectPrefill()
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            DispatchQueue.main.async {
                self.parent.status = .failed("Erreur de chargement — vérifie la connexion")
            }
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            DispatchQueue.main.async {
                self.parent.status = .failed("Impossible de joindre help.snapchat.com")
            }
        }

        /// Page de confirmation Zendesk : /hc/requests/<id> → ticket créé par LE SITE.
        func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
            guard let url = webView.url else { return }
            if let range = url.path.range(of: "/requests/", options: .backwards),
               let id = Int(url.path[range.upperBound...].prefix(12)) {
                DispatchQueue.main.async {
                    self.parent.onDone(TicketResult(id: id, url: url.absoluteString, status: "new"))
                }
            }
        }

        // MARK: pré-remplissage

        private func injectPrefill() {
            guard let webView = webView else { return }
            webView.evaluateJavaScript(Self.prefillJS(payload: Self.payload(profile: parent.profile, chatType: parent.chatType, friend: parent.friend)), completionHandler: nil)
        }

        static func payload(profile: Profile, chatType: ChatType, friend: String) -> [String: String] {
            let description = profile.description.trimmingCharacters(in: .whitespacesAndNewlines)
            let target = friend
            let comment = description.isEmpty
                ? "Bonjour, je souhaite restaurer ma Snapflamme perdue avec \(target). Merci de me répondre à \(profile.contactEmail)."
                : description
            return [
                "email": profile.contactEmail.trimmingCharacters(in: .whitespacesAndNewlines),
                "name": profile.name.trimmingCharacters(in: .whitespacesAndNewlines),
                "username": profile.username.trimmingCharacters(in: .whitespacesAndNewlines),
                "accountEmail": profile.accountEmail.trimmingCharacters(in: .whitespacesAndNewlines),
                "mobile": profile.mobile.trimmingCharacters(in: .whitespacesAndNewlines),
                "description": comment,
                "chatType": chatType.chatTypeTag,
                "friend": friend,
                "friendFieldId": chatType == .individual ? "24369736" : "36936522119316"
            ]
        }

        /// JS de pré-remplissage : sélecteurs multiples (template classique ET
        /// Corona), setters natifs + événements (compatibilité React), boucle
        /// 20 passes (~18 s) pour attendre l'hydratation, rapport au natif.
        static func prefillJS(payload: [String: String]) -> String {
            let dataJSON: String
            if let d = try? JSONSerialization.data(withJSONObject: payload),
               let s = String(data: d, encoding: .utf8) {
                dataJSON = s
            } else {
                dataJSON = "{}"
            }
            return """
            (function() {
              var D = \(dataJSON);
              function qs(list) {
                for (var i = 0; i < list.length; i++) {
                  try { var el = document.querySelector(list[i]); if (el) return el; } catch(e) {}
                }
                return null;
              }
              function fieldById(id) {
                return qs([
                  '[name="request[custom_fields]['+id+']"]',
                  '#request-custom-fields-'+id,
                  '[data-field-id="'+id+'"]',
                  '[id*="'+id+'"]'
                ]);
              }
              function setVal(el, value) {
                if (!el) return false;
                var proto = el.tagName === 'SELECT' ? window.HTMLSelectElement.prototype :
                  (el.tagName === 'TEXTAREA' ? window.HTMLTextAreaElement.prototype : window.HTMLInputElement.prototype);
                var desc = Object.getOwnPropertyDescriptor(proto, 'value');
                try { if (desc && desc.set) desc.set.call(el, value); else el.value = value; } catch(e) { el.value = value; }
                ['input','change','blur'].forEach(function(ev){
                  try { el.dispatchEvent(new Event(ev, {bubbles:true})); } catch(e) {}
                });
                return true;
              }
              var FOUND = {};
              function fillPass() {
                var email = qs(['input[name="request[anonymous_requester_email]"]','#request-anonymous-requester-email','input[type="email"]']);
                if (email && !email.value) { setVal(email, D.email); FOUND.email = true; }
                var nm = qs(['input[name="request[name]"]','#request-name']);
                if (nm && !nm.value) { setVal(nm, D.name); FOUND.name = true; }
                var desc = qs(['textarea[name="request[description]"]','#request-description','textarea']);
                if (desc && !desc.value) { setVal(desc, D.description); FOUND.description = true; }
                var un = fieldById('24281229');
                if (un && !un.value) { setVal(un, D.username); FOUND.username = true; }
                var ae = fieldById('24335325');
                if (ae && D.accountEmail && !ae.value) { setVal(ae, D.accountEmail); FOUND.accountEmail = true; }
                var mo = fieldById('24369716');
                if (mo && !mo.value) { setVal(mo, D.mobile); FOUND.mobile = true; }
                var sel = document.querySelector('select[name="request[custom_fields][20471844629908]"]');
                if (!sel) {
                  var all = document.querySelectorAll('select');
                  for (var i = 0; i < all.length; i++) {
                    if (all[i].querySelector('option[value="'+D.chatType+'"]')) { sel = all[i]; break; }
                  }
                }
                if (sel) { setVal(sel, D.chatType); FOUND.chatType = true; }
                var fr = fieldById(D.friendFieldId);
                if (fr && !fr.value) { setVal(fr, D.friend); FOUND.friend = true; }
                return FOUND;
              }
              var passes = 0;
              var iv = setInterval(function() {
                passes++;
                fillPass();
                var count = 0;
                for (var k in FOUND) count++;
                try { window.webkit.messageHandlers.snapfill_fill.postMessage(JSON.stringify({count: count, pass: passes})); } catch(e) {}
                if (passes >= 20) clearInterval(iv);
              }, 900);
            })();
            """
        }

        // MARK: envoi PAR LE SITE

        @objc func submitPage() {
            guard let webView = webView else { return }
            let js = """
            (function() {
              var form = document.querySelector('form#new_request') || document.querySelector('form[action*="/requests"]');
              var btn = document.querySelector('#request-submit-button') ||
                        document.querySelector('form input[type="submit"]') ||
                        document.querySelector('form button[type="submit"]');
              if (btn) { btn.click(); return 'clicked'; }
              if (form) { if (form.requestSubmit) { form.requestSubmit(); return 'submitted'; } form.submit(); return 'forced'; }
              return 'notfound';
            })();
            """
            webView.evaluateJavaScript(js, completionHandler: nil)
        }
    }
}
