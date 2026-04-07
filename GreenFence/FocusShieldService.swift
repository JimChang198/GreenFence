import FamilyControls
import Foundation
import ManagedSettings

/// 專注時段進行中時，透過 Screen Time API 套用封鎖；結束時清除。
@MainActor
enum FocusShieldService {
    private static let store = ManagedSettingsStore()

    static func applyShield(for blocklist: Blocklist) async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
        } catch {
            return
        }

        store.clearAllSettings()

        var selection = FamilyActivitySelection()
        if let data = blocklist.appSelectionEncoded,
           let decoded = try? PropertyListDecoder().decode(FamilyActivitySelection.self, from: data) {
            selection = decoded
        }

        store.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens

        let categories = selection.categoryTokens
        if categories.isEmpty {
            store.shield.applicationCategories = nil
            store.shield.webDomainCategories = nil
        } else {
            store.shield.applicationCategories = .specific(categories, except: [])
            store.shield.webDomainCategories = .specific(categories, except: [])
        }

        store.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens

        if blocklist.blockAllWebBrowsing {
            store.webContent.blockedByFilter = .all(except: [])
        } else {
            let capped = blocklist.webDomains.prefix(50)
            let domainSet = Set(capped.map { WebDomain(domain: $0) })
            if domainSet.isEmpty {
                store.webContent.blockedByFilter = nil
            } else {
                store.webContent.blockedByFilter = .specific(domainSet)
            }
        }
    }

    static func clearShield() {
        store.clearAllSettings()
    }
}
