import Foundation
import ManagedSettings
import ManagedSettingsUI
import UIKit

/// Shield 外觀與事件記錄。系統在阻擋畫面顯示時呼叫；依 Apple 規範此擴充**不可**發網路請求，僅能寫入 App Group。
final class ShieldConfigurationExtension: ShieldConfigurationDataSource {
    private static let locBundle = Bundle(for: ShieldConfigurationExtension.self)

    private static func L(_ key: String) -> String {
        String(localized: String.LocalizationValue(key), bundle: locBundle)
    }

    private func paletteShield(title: String, subtitle: String) -> ShieldConfiguration {
        let bg = UIColor(red: 0.72, green: 0.82, blue: 0.76, alpha: 1)
        let titleColor = UIColor(red: 0.15, green: 0.18, blue: 0.16, alpha: 1)
        let accent = UIColor(red: 0.29, green: 0.40, blue: 0.32, alpha: 1)
        return ShieldConfiguration(
            backgroundColor: bg,
            icon: UIImage(systemName: "leaf.fill"),
            title: ShieldConfiguration.Label(text: title, color: titleColor),
            subtitle: ShieldConfiguration.Label(text: subtitle, color: titleColor.withAlphaComponent(0.85)),
            primaryButtonLabel: ShieldConfiguration.Label(text: Self.L("shield_ok"), color: .white),
            primaryButtonBackgroundColor: accent
        )
    }

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        let name = application.localizedDisplayName ?? Self.L("generic_app")
        RestrictionNotifyQueue.recordAttemptIfNeeded(kind: "app", title: name, detail: "")
        return paletteShield(
            title: Self.L("shield_cannot_open"),
            subtitle: String(format: Self.L("shield_app_blocked"), name)
        )
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        let name = application.localizedDisplayName ?? Self.L("generic_app")
        let cat = category.localizedDisplayName ?? Self.L("shield_category")
        RestrictionNotifyQueue.recordAttemptIfNeeded(kind: "appCategory", title: name, detail: cat)
        return paletteShield(
            title: Self.L("shield_cannot_open"),
            subtitle: String(format: Self.L("shield_app_category_blocked"), name, cat)
        )
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        let label = webDomain.domain ?? Self.L("generic_website")
        RestrictionNotifyQueue.recordAttemptIfNeeded(kind: "webDomain", title: label, detail: "")
        return paletteShield(
            title: Self.L("shield_web_blocked_title"),
            subtitle: String(format: Self.L("shield_web_blocked"), label)
        )
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        let label = webDomain.domain ?? Self.L("generic_website")
        let cat = category.localizedDisplayName ?? Self.L("shield_category")
        RestrictionNotifyQueue.recordAttemptIfNeeded(kind: "webCategory", title: label, detail: cat)
        return paletteShield(
            title: Self.L("shield_web_blocked_title"),
            subtitle: String(format: Self.L("shield_web_category_blocked"), label, cat)
        )
    }
}
