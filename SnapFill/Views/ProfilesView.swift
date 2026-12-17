import SwiftUI

/// Choix du profil actif — style maison.
struct ProfilesView: View {
    @EnvironmentObject private var store: ProfileStore
    @State private var creating = false

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(store.profiles) { profile in
                        profileRow(profile)
                    }
                    addButton
                }
                .padding(16)
            }
        }
        .navigationTitle("Profils")
        .background(darkNav)
    }

    private var darkNav: some View {
        ScreenBackground().ignoresSafeArea(.all, edges: .top)
    }

    private func profileRow(_ profile: Profile) -> some View {
        let isActive = store.activeProfileID == profile.id
        return HStack(spacing: 10) {
            NavigationLink(destination: ProfileEditorView(profile: profile)) {
                HStack(spacing: 12) {
                    Image(systemName: isActive ? "flame.fill" : "person.crop.circle")
                        .font(.title3)
                        .foregroundColor(isActive ? Design.flame : Design.muted)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(profile.name.isEmpty ? "Profil" : profile.name)
                            .font(.system(.body, design: .rounded).weight(.bold))
                            .foregroundColor(Design.text)
                        Text(profile.username.isEmpty ? (profile.contactEmail.isEmpty ? "—" : profile.contactEmail) : profile.username)
                            .font(.system(.caption))
                            .foregroundColor(Design.muted)
                    }
                    Spacer()
                    if isActive {
                        Text("ACTIF")
                            .font(.system(.caption2, design: .rounded).weight(.bold))
                            .foregroundColor(.black)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Design.flame))
                    }
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .foregroundColor(Design.muted)
                }
            }
            .buttonStyle(.plain)

            Button {
                store.delete(id: profile.id)
            } label: {
                Image(systemName: "trash")
                    .font(.subheadline)
                    .foregroundColor(Design.danger)
            }
            .buttonStyle(.plain)
        }
        .card(isActive)
    }

    private var addButton: some View {
        Button {
            creating = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "plus")
                Text("Nouveau profil")
            }
            .font(.system(.subheadline, design: .rounded).weight(.bold))
            .foregroundColor(Design.flame)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Design.flame.opacity(0.5), lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
        .background(
            NavigationLink(
                destination: ProfileEditorView(profile: Profile(name: "Profil \(store.profiles.count + 1)")),
                isActive: $creating
            ) { EmptyView() }
            .hidden()
        )
    }
}
