import Foundation
import SwiftUI

/// Configuration de SnapFill — formulaire « Snapstreaks Restore » de Snapchat.
///
/// Toutes ces valeurs ont été vérifiées sur le formulaire web réel :
/// https://help.snapchat.com/hc/fr-fr/requests/new?co=true&ticket_form_id=149423
struct AppConstants {
    /// Base de l'API Zendesk hébergée par Snapchat (Help Center).
    static let zendeskBaseURL = "https://help.snapchat.com"

    /// ID du formulaire « Snapstreaks Restore ».
    static let ticketFormID = 149423

    // MARK: - IDs des champs du formulaire (API Zendesk)

    /// Nom d'utilisateur Snapchat du demandeur.
    static let fieldUsername = 24281229
    /// E-mail associé au compte Snapchat.
    static let fieldAccountEmail = 24335325
    /// Numéro mobile (avec indicatif).
    static let fieldMobile = 24369716
    /// Type de conversation (champ tagger).
    static let fieldChatType = 20471844629908
    /// Nom d'utilisateur de l'ami (mode « un ami »).
    static let fieldFriendUsername = 24369736
    /// Nom du groupe (mode « groupe »).
    static let fieldGroupName = 36936522119316
    /// Description / message du ticket.
    static let fieldDescription = 22808619

    // MARK: - Valeurs du menu « Type de conversation »

    static let chatTypeIndividual = "snapstreak_restoration_individual"
    static let chatTypeGroup = "snapstreak_restoration_group"

    /// Objet EXACT du ticket (pré-sélectionné par le formulaire web).
    /// Un autre sujet fait créer le ticket SANS qu'il soit traité.
    static let subject = "Snapstreaks Restore"

    /// Sitekey reCAPTCHA v3 du formulaire Snapchat.
    static let recaptchaSiteKey = "6Lc6H1UrAAAAAOk1jhtl8xM3ppYNtG5e27BK8RNU"

    /// URL de la VRAIE page de formulaire (fr-fr, co=true). Le WKWebView la
    /// charge pour que reCAPTCHA s'initialise avec une origine valide —
    /// un HTML local (about:blank) produirait un token refusé par Snapchat.
    static let formURL = URL(string: "https://help.snapchat.com/hc/fr-fr/requests/new?co=true&ticket_form_id=149423")!
}

/// Couleurs de l'identité SnapFill (icône jaune).
enum AppTheme {
    static let accent = Color(red: 0.988, green: 0.765, blue: 0.031)
    static let accentUI = UIColor(red: 0.988, green: 0.765, blue: 0.031, alpha: 1)
}
