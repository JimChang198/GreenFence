import SwiftUI

struct PlaceholderTabView: View {
    let title: String
    let systemImage: String
    let message: String

    var body: some View {
        NavigationStack {
            ZStack {
                GFTheme.background.ignoresSafeArea()

                VStack(spacing: 16) {
                    Image(systemName: systemImage)
                        .font(.system(size: 48))
                        .foregroundStyle(GFTheme.sageGreen)
                    Text(message)
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 32)
                }
            }
            .navigationTitle(title)
        }
    }
}

#Preview {
    PlaceholderTabView(title: "聲音", systemImage: "music.note", message: "範例")
}
