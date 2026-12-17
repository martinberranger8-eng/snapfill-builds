import Foundation

/// Validation des données avant ouverture du formulaire pré-rempli.
///
/// (L'ancienne soumission API native a été RETIRÉE : le ticket doit partir
/// comme depuis le site — le formulaire officiel se remplit tout seul dans la
/// WebView et s'envoie avec son propre jeton reCAPTCHA, la seule voie dont la
/// restauration est prouvée « comme avec le site ».)
enum ZendeskService {
    static func validate(
        profile: Profile,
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
            throw ZendeskError.invalid("Ton pseudo Snapchat est requis : remplis-le dans le profil (sans lui, Snapchat ne peut pas retrouver ton compte).")
        }
        if contactEmail.isEmpty {
            throw ZendeskError.invalid("L'e-mail de contact est requis : c'est là que Snapchat répond (sous environ 2 heures).")
        }
        if !isValidEmail(contactEmail) {
            throw ZendeskError.invalid("L'e-mail de contact « \(contactEmail) » n'est pas une adresse valide — vérifie l'orthographe.")
        }
        if !accountEmail.isEmpty && !isValidEmail(accountEmail) {
            throw ZendeskError.invalid("L'e-mail associé au compte « \(accountEmail) » n'est pas une adresse valide.")
        }
        if mobile.isEmpty {
            throw ZendeskError.invalid("Le numéro mobile est obligatoire (avec l'indicatif, ex. +33 6 12 34 56 78).")
        }
        if friend.isEmpty {
            throw ZendeskError.invalid("Remplis le pseudo de l'ami·e (ou choisis un pseudo enregistré).")
        }
        if group.isEmpty {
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
}

enum ZendeskError: LocalizedError {
    case invalid(String)
    var errorDescription: String? { errorLocalizedMessage }
    private var errorLocalizedMessage: String {
        switch self {
        case .invalid(let d): return d
        }
    }
}
