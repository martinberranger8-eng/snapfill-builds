import Foundation

/// Un profil contient TOUTES les valeurs pré-remplies du formulaire.
/// Seuls le type de conversation et le pseudo de l'ami / du groupe
/// restent libres au moment de l'envoi.
struct Profile: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var contactEmail: String
    var username: String
    var accountEmail: String
    var mobile: String
    var description: String

    init(
        id: UUID = UUID(),
        name: String = "",
        contactEmail: String = "",
        username: String = "",
        accountEmail: String = "",
        mobile: String = "",
        description: String = ""
    ) {
        self.id = id
        self.name = name
        self.contactEmail = contactEmail
        self.username = username
        self.accountEmail = accountEmail
        self.mobile = mobile
        self.description = description
    }
}

/// Type de conversation du formulaire (« Chat Type »).
enum ChatType: String, CaseIterable, Codable {
    case individual
    case group

    var label: String {
        switch self {
        case .individual: return "Un ami"
        case .group: return "Un groupe"
        }
    }

    /// Valeur EXACTE du menu déroulant du formulaire web.
    var chatTypeTag: String {
        switch self {
        case .individual: return AppConstants.chatTypeIndividual
        case .group: return AppConstants.chatTypeGroup
        }
    }
}

/// Réponse de l'API Zendesk après une soumission réussie.
struct TicketResult: Codable {
    let id: Int
    let url: String?
    let status: String?
}
