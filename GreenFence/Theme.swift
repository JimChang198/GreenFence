import SwiftUI

/// Freedom-inspired palette: mint background, forest green accents.
enum GFTheme {
    /// 較深的薄荷綠底，搭配深色字在深色模式／List 上仍可讀。
    static let background = Color(red: 0.72, green: 0.82, blue: 0.76)
    static let card = Color.white
    static let forestGreen = Color(red: 0.29, green: 0.40, blue: 0.32) // #4A6752
    static let sageGreen = Color(red: 0.53, green: 0.65, blue: 0.48) // #86A77B
    static let mutedGreen = Color(red: 0.42, green: 0.56, blue: 0.47)
    static let titleText = Color(red: 0.15, green: 0.18, blue: 0.16)
    static let secondaryLabel = Color.secondary
    static let segmentInactive = Color.white
    static let pillBackground = Color(red: 0.88, green: 0.93, blue: 0.90)
}

struct GFCard<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .background(GFTheme.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: Color.black.opacity(0.04), radius: 8, y: 2)
    }
}
