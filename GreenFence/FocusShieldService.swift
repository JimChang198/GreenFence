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
            let domainSet = Self.webDomainFilterSet(from: blocklist.webDomains)
            if domainSet.isEmpty {
                store.webContent.blockedByFilter = nil
            } else {
                store.webContent.blockedByFilter = .specific(domainSet)
            }
        }
    }

    /// 將儲存的主機名轉成 `WebDomain`，並為每個 apex 主機補上 `www.` 變體（Safari 常見為 `www.example.com`，僅擋 `example.com` 時可能仍會放行）。
    private static func webDomainFilterSet(from hosts: [String]) -> Set<WebDomain> {
        var set = Set<WebDomain>()
        for raw in hosts {
            let h = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !h.isEmpty else { continue }
            set.insert(WebDomain(domain: h))
            if !h.hasPrefix("www.") {
                set.insert(WebDomain(domain: "www.\(h)"))
            }
        }
        return set
    }

    static func clearShield() {
        store.clearAllSettings()
    }
}
