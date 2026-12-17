import Foundation

/// Soumission du ticket « Snapstreaks Restore » via l'API JSON Zendesk.
///
/// Connaissances intégrées (issues de la session 1.x, chacune a coûté une
/// version cassée) :
/// 1. `ticket_form_id` DOIT être À L'INTÉRIEUR de `request` (comme le
///    formulaire web `request[ticket_form_id]`) — à la racine du payload,
///    Zendesk ignore les champs conditionnels et Snapchat ne traite rien.
/// 2. `g-recaptcha-response` DOIT être présent dans le payload — sans lui
///    le ticket est créé mais les champs ne sont pas sauvegardés.
/// 3. Le token doit être VALIDE (généré par reCAPTCHA dans le WKWebView sur
///    la vraie page) — SnapFill refuse d'envoyer sans token.
/// 4. Le sujet DOIT être exactement « Snapstreaks Restore ».
/// 5. Le CSRF provient de `/api/v2/users/me.json` (user.authenticity_token,
///    cookie _zendesk_csrf_token posé automatiquement par URLSession).
enum ZendeskError: LocalizedError {
    case invalid(String)
    case network(String)
    case http(Int, String)
    case validation([String])

    var errorDescription: String? {
        switch self {
        case .invalid(let d): return d
        case .network(let d): return d
        case .http(_, let d): return d
        case .validation(let ds): return ds.joined(separator: "\n")
        }
    }
}

final class ZendeskService {
    static let shared = ZendeskService()

    private var csrfToken: String?
    private let lock = NSLock()

    /// Validation française côté client — tout ce qui ferait échouer la
    /// restauration doit être bloqué AVANT l'envoi.
    static func validate(
        profile: Profile,
        chatType: ChatType,
        friendUsername: String,
        groupName: String
    ) throws {
        let contactEmail = profile.contactEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        let accountEmail = profile.accountEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        let username = profile.username.trimmingCharacters(in: .whitespacesAndNewlines)
        let mobile = profile.mobile.trimmingCharacters(in: .whitespacesAndNewlines)
        let friend = friendUsername.trimmingCharacters(in: .whitespacesAndNewlines)
        let group = groupName.trimmingCharacters(in: .whitespacesAndNewlines)

        if username.isEmpty {
            throw ZendeskError.invalid("Ton nom d'utilisateur Snapchat est requis : remplis-le dans le profil (sans lui, Snapchat ne peut pas retrouver ton compte).")
        }
        if contactEmail.isEmpty {
            throw ZendeskError.invalid("L'e-mail de contact est requis : c'est là que Snapchat répond (réponse sous environ 2 heures).")
        }
        if !isValidEmail(contactEmail) {
            throw ZendeskError.invalid("L'e-mail de contact « \(contactEmail) » n'est pas une adresse valide — vérifie l'orthographe (une erreur ici = flamme non restaurée).")
        }
        if !accountEmail.isEmpty && !isValidEmail(accountEmail) {
            throw ZendeskError.invalid("L'e-mail associé au compte « \(accountEmail) » n'est pas une adresse valide.")
        }
        if mobile.isEmpty {
            throw ZendeskError.invalid("Le numéro mobile est obligatoire (avec l'indicatif, ex. +33 6 12 34 56 78).")
        }
        if friend.isEmpty && chatType == .individual {
            throw ZendeskError.invalid("Remplis le nom d'utilisateur de l'ami (ou choisis un pseudo enregistré).")
        }
        if group.isEmpty && chatType == .group {
            throw ZendeskError.invalid("Remplis le nom du groupe.")
        }
    }

    static func isValidEmail(_ email: String) -> Bool {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        let pattern = "^[A-Z0-9._%+-]+@[A-Z0-9.-]+\\.[A-Z]{2,}$"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return false }
        let range = NSRange(location: 0, length: trimmed.utf16.count)
        return regex.firstMatch(in: trimmed, options: [], range: range) != nil
    }

    /// CSRF Zendesk (requis pour toute écriture).
    private func fetchCSRFToken() async throws -> String {
        lock.lock()
        let cached = csrfToken
        lock.unlock()
        if let cached = cached { return cached }

        guard let url = URL(string: AppConstants.zendeskBaseURL + "/api/v2/users/me.json") else {
            throw ZendeskError.invalid("URL invalide.")
        }
        var req = URLRequest(url: url)
        req.timeoutInterval = 30
        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else {
            throw ZendeskError.network("Réponse invalide de l'API.")
        }
        guard (200..<300).contains(http.statusCode) else {
            throw ZendeskError.http(http.statusCode, "Initialisation de la soumission impossible (HTTP \(http.statusCode)). Vérifie ta connexion et réessaie.")
        }
        struct CSRFWrapper: Decodable {
            let user: CSRFUser
        }
        struct CSRFUser: Decodable {
            let authenticityToken: String
            enum CodingKeys: String, CodingKey { case authenticityToken = "authenticity_token" }
        }
        do {
            let wrapper = try JSONDecoder().decode(CSRFWrapper.self, from: data)
            lock.lock()
            csrfToken = wrapper.user.authenticityToken
            lock.unlock()
            return wrapper.user.authenticityToken
        } catch {
            throw ZendeskError.network("Réponse d'initialisation inattendue du serveur.")
        }
    }

    /// Soumet le ticket avec TOUTES les valeurs pré-remplies + le token
    /// reCAPTCHA valide. Zéro saisie manuelle nécessaire.
    func submit(
        profile: Profile,
        chatType: ChatType,
        friendUsername: String,
        groupName: String,
        recaptchaToken: String
    ) async throws -> TicketResult {
        try Self.validate(profile: profile, chatType: chatType, friendUsername: friendUsername, groupName: groupName)

        let contactEmail = profile.contactEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        let accountEmail = profile.accountEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        let username = profile.username.trimmingCharacters(in: .whitespacesAndNewlines)
        let mobile = profile.mobile.trimmingCharacters(in: .whitespacesAndNewlines)
        let friend = friendUsername.trimmingCharacters(in: .whitespacesAndNewlines)
        let group = groupName.trimmingCharacters(in: .whitespacesAndNewlines)
        let description = profile.description.trimmingCharacters(in: .whitespacesAndNewlines)

        let csrf = try await fetchCSRFToken()
        guard let url = URL(string: AppConstants.zendeskBaseURL + "/api/v2/requests") else {
            throw ZendeskError.invalid("URL invalide.")
        }

        // Champs du formulaire pré-remplis depuis le profil.
        var customFields: [[String: Any]] = []
        func addField(_ id: Int, _ value: String) {
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return }
            customFields.append(["id": id, "value": trimmed])
        }
        addField(AppConstants.fieldUsername, username)
        addField(AppConstants.fieldAccountEmail, accountEmail)
        addField(AppConstants.fieldMobile, mobile)
        addField(AppConstants.fieldChatType, chatType.chatTypeTag)
        addField(AppConstants.fieldFriendUsername, friend)
        addField(AppConstants.fieldGroupName, group)
        addField(AppConstants.fieldDescription, description)

        let comment: String
        if !description.isEmpty {
            comment = description
        } else {
            let target = chatType == .individual ? friend : group
            let kind = chatType.label.lowercased()
            comment = "Bonjour, je souhaite restaurer ma Snapflamme perdue avec \(target) (\(kind)). Merci de me répondre à \(contactEmail)."
        }

        let displayName = profile.name.trimmingCharacters(in: .whitespacesAndNewlines)
        var body: [String: Any] = [
            "subject": AppConstants.subject,
            "comment": ["body": comment]
        ]
        body["requester"] = [
            "name": displayName.isEmpty ? contactEmail : displayName,
            "email": contactEmail
        ]
        if !customFields.isEmpty {
            body["custom_fields"] = customFields
        }
        // (1) ticket_form_id à l'INTÉRIEUR de request — jamais à la racine.
        body["ticket_form_id"] = AppConstants.ticketFormID

        var payload: [String: Any] = ["request": body]
        // (2) g-recaptcha-response DOIT être présent — (3) token valide uniquement.
        payload["g-recaptcha-response"] = recaptchaToken

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 30
        req.setValue("application/json;charset=utf-8", forHTTPHeaderField: "Content-Type")
        req.setValue(csrf, forHTTPHeaderField: "X-CSRF-Token")
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else {
            throw ZendeskError.network("Réponse invalide de l'API.")
        }

        if (200..<300).contains(http.statusCode) {
            struct TicketResponseWrapper: Decodable { let request: TicketResult }
            if let wrapper = try? JSONDecoder().decode(TicketResponseWrapper.self, from: data) {
                return wrapper.request
            }
            if let flat = try? JSONDecoder().decode(TicketResult.self, from: data) {
                return flat
            }
            return TicketResult(id: 0, url: nil, status: nil)
        }

        // 422 : extraire les détails de validation renvoyés par Zendesk.
        var details: [String] = []
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            collectDescriptions(json["details"], into: &details)
        }
        if !details.isEmpty {
            throw ZendeskError.validation(details)
        }
        throw ZendeskError.http(http.statusCode, "La demande n'a pas pu être envoyée (HTTP \(http.statusCode)). Réessaie dans un instant.")
    }

    private func collectDescriptions(_ node: Any?, into out: inout [String]) {
        if let dict = node as? [String: Any] {
            if let desc = dict["description"] as? String {
                out.append(desc)
            }
            for value in dict.values {
                collectDescriptions(value, into: &out)
            }
        } else if let array = node as? [Any] {
            for item in array {
                collectDescriptions(item, into: &out)
            }
        }
    }
}
