import SwiftUI

struct PlaceholderTabView: View {
    var titleKey: String
    var systemImage: String
    var messageKey: String

    var body: some View {
        NavigationStack {
            ZStack {
                GFTheme.background.ignoresSafeArea()

                VStack(spacing: 16) {
                    Image(systemName: systemImage)
                        .font(.system(size: 48))
                        .foregroundStyle(GFTheme.sageGreen)
                    Text(l10n: messageKey)
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 32)
                }
            }
            .navigationTitle(L10n.t(titleKey))
        }
    }
}

#Preview {
    PlaceholderTabView(titleKey: "tab_sounds", systemImage: "music.note", messageKey: "placeholder_sounds_message")
}
