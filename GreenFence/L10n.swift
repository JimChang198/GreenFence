import Foundation
import SwiftUI

/// String Catalog（`Localizable.xcstrings`）鍵值輔助。
enum L10n {
    static func t(_ key: String, bundle: Bundle = .main) -> String {
        String(localized: String.LocalizationValue(key), bundle: bundle)
    }
}

extension Text {
    /// 以 String Catalog 鍵建立文字。
    init(l10n key: String, bundle: Bundle = .main) {
        self.init(String(localized: String.LocalizationValue(key), bundle: bundle))
    }
}
