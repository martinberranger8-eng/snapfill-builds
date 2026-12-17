import SwiftUI
import UIKit

/// Système de design SnapFill — « la flamme compte ».
///
/// Plan (méthode frontend-design, 2 passes) :
/// - Idée unique : la flamme au centre, alimentée par le profil — tout écran
///   montre de combien de « carburant » la demande dispose.
/// - Signature : la carte flamme avec sa traînée de 24 points (le cycle 24 h
///   d'une Snapflamme) qui s'allume à mesure que le profil se remplit.
/// - Palette : noir chaud (flamme la nuit) + jaune flamme, PAS de gradients
///   génériques violet/bleu, PAS de cream+serif.
/// - Pairing : SF Rounded (display) + SF Pro (texte) — natif iOS.
enum Design {
    static let bg = Color(red: 0.051, green: 0.047, blue: 0.039)          // #0D0C0A
    static let surface = Color(red: 0.098, green: 0.090, blue: 0.071)     // #191712
    static let elevated = Color(red: 0.125, green: 0.114, blue: 0.086)    // #201D16
    static let hairline = Color(red: 1, green: 0.780, blue: 0.039).opacity(0.16)
    static let text = Color(red: 0.965, green: 0.945, blue: 0.906)        // #F6F1E7
    static let muted = Color(red: 0.635, green: 0.604, blue: 0.549)       // #A29A8C
    static let flame = Color(red: 1.0, green: 0.776, blue: 0.039)         // #FFC60A
    static let ember = Color(red: 1.0, green: 0.478, blue: 0.184)         // #FF7A2F
    static let ok = Color(red: 0.345, green: 0.839, blue: 0.553)          // #58D68D
    static let danger = Color(red: 1.0, green: 0.384, blue: 0.349)        // #FF6259

    static let flameUI = UIColor(red: 1.0, green: 0.776, blue: 0.039, alpha: 1)
}

/// Fond d'écran général (noir chaud, sous tout le contenu).
struct ScreenBackground: View {
    var body: some View {
        ZStack {
            Design.bg.ignoresSafeArea()
            GeometryReader { geo in
                LinearGradient(
                    colors: [Design.ember.opacity(0.10), Color.clear],
                    startPoint: .top, endPoint: .center
                )
                .frame(height: geo.size.height * 0.45)
                .ignoresSafeArea()
            }
        }
    }
}

/// Carte de surface standard.
struct CardBackground: ViewModifier {
    var elevatedLevel: Bool = false
    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(elevatedLevel ? Design.elevated : Design.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Design.hairline, lineWidth: 1)
            )
    }
}

extension View {
    func card(_ elevated: Bool = false) -> some View {
        modifier(CardBackground(elevatedLevel: elevated))
    }
}

/// Bouton principal « flamme » — signature de l'app.
struct FlameButtonStyle: ButtonStyle {
    var disabled = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.headline, design: .rounded).weight(.bold))
            .foregroundColor(disabled ? Design.muted : Color.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        disabled
                        ? AnyShapeStyle(Design.elevated)
                        : AnyShapeStyle(LinearGradient(
                            colors: [Design.flame, Design.ember],
                            startPoint: .topLeading, endPoint: .bottomTrailing))
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// Puce (pseudo enregistré, tag).
struct Chip: View {
    let text: String
    var action: (() -> Void)?
    var body: some View {
        Group {
            if let action = action {
                Button(action: action) { label }
            } else {
                label
            }
        }
    }
    private var label: some View {
        Text(text)
            .font(.system(.caption, design: .rounded).weight(.semibold))
            .foregroundColor(Design.flame)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Capsule().fill(Design.flame.opacity(0.12)))
            .overlay(Capsule().strokeBorder(Design.hairline, lineWidth: 1))
    }
}

/// En-tête de section : petite capitales arrondies, couleur atténuée.
struct SectionLabel: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(.caption, design: .rounded).weight(.bold))
            .foregroundColor(Design.muted)
            .tracking(0.8)
            .textCase(.uppercase)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Champ texte sur fond élevé (pas de Form système).
struct StyledTextField: View {
    let placeholder: String
    @Binding var value: String
    var keyboard: UIKeyboardType = .default
    var disableAutocorrect = false

    var body: some View {
        TextField(placeholder, text: $value)
            .keyboardType(keyboard)
            .disableAutocorrection(disableAutocorrect)
            .textInputAutocapitalization(.none)
            .foregroundColor(Design.text)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Design.bg.opacity(0.65))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Design.hairline, lineWidth: 1)
            )
    }
}

/// SIGNATURE — la flamme avec sa traînée de 24 points (cycle 24 h).
/// `fuel` : 0…1, le carburant (= proportion du profil pré-rempli).
struct FlameGauge: View {
    let fuel: CGFloat
    @State private var pulsing = false

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Design.ember.opacity(0.55 * fuel + 0.08), Color.clear],
                            center: .center, startRadius: 8, endRadius: 84
                        )
                    )
                    .frame(width: 168, height: 168)
                Image(systemName: "flame.fill")
                    .font(.system(size: 64, weight: .bold))
                    .foregroundStyle(
                        LinearGradient(colors: [Design.flame, Design.ember],
                                       startPoint: .top, endPoint: .bottom)
                    )
                    .scaleEffect(pulsing && fuel > 0.99 ? 1.06 : 1.0)
                    .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true), value: pulsing)
            }
            .onAppear { pulsing = true }

            // Traînée 24 h : chaque point = une heure, allumé selon le carburant.
            HStack(spacing: 4) {
                ForEach(0..<24, id: \.self) { hour in
                    Circle()
                        .fill(CGFloat(hour) / 24 < fuel ? AnyShapeStyle(Design.flame) : AnyShapeStyle(Design.elevated))
                        .frame(width: 6, height: 6)
                }
            }
        }
    }
}

/// Rangée clé/valeur des récapitulatifs.
struct RecapRow: View {
    let label: String
    let value: String
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .foregroundColor(Design.muted)
                .frame(width: 128, alignment: .leading)
            Text(value.isEmpty ? "—" : value)
                .font(.system(.subheadline))
                .foregroundColor(value.isEmpty ? Design.muted : Design.text)
                .lineLimit(2)
        }
    }
}

/// Barre de navigation assortie au thème sombre.
enum DesignAppearance {
    static func apply() {
        let nav = UINavigationBarAppearance()
        nav.configureWithOpaqueBackground()
        nav.backgroundColor = UIColor(red: 0.051, green: 0.047, blue: 0.039, alpha: 1)
        nav.titleTextAttributes = [
            .foregroundColor: Design.flameUI,
            .font: (UIFont.systemFont(ofSize: 17, weight: .bold).withDesign(.rounded) ?? UIFont.boldSystemFont(ofSize: 17))
        ]
        nav.largeTitleTextAttributes = [
            .foregroundColor: UIColor(red: 0.965, green: 0.945, blue: 0.906, alpha: 1),
            .font: (UIFont.systemFont(ofSize: 30, weight: .bold).withDesign(.rounded) ?? UIFont.boldSystemFont(ofSize: 30))
        ]
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().tintColor = Design.flameUI
    }
}
