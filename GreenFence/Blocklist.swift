import Foundation

/// Meta／Messaging／Search Engines 等類別一鍵套用時合併的 App／類別子集（關閉該類別時會自總選取中精準移除）。
struct CategoryOverlayPayload: Codable, Equatable, Hashable {
    var meta: Data?
    var messaging: Data?
    var searchEngines: Data?

    var isEffectivelyEmpty: Bool {
        meta == nil && messaging == nil && searchEngines == nil
    }
}

struct Blocklist: Codable, Identifiable, Equatable, Hashable {
    
    var id: UUID
    var name: String
    var createdAt: Date
    var modifiedAt: Date
    /// 使用者手動輸入的網域（已正規化，小寫、無 www 前綴）。
    var webDomains: [String]
    var blockAllWebBrowsing: Bool
    /// `FamilyActivitySelection` 的 PropertyList 編碼資料（需 Family Controls 能力與授權）。
    var appSelectionEncoded: Data?
    /// 舊版：類別曾合併 App 子集；目前類別僅網域，儲存清單時會寫入 `nil`。保留欄位以相容舊資料解碼。
    var socialCategoryOverlayEncoded: Data?
    /// 舊版：見 `socialCategoryOverlayEncoded`。
    var categoryOverlays: CategoryOverlayPayload?
    /// 選取項目數量摘要（App／類別／系統網域代幣），在儲存選取時更新。
    var appSelectionItemCount: Int

    init(
        id: UUID = UUID(),
        name: String,
        createdAt: Date = Date(),
        modifiedAt: Date = Date(),
        webDomains: [String] = [],
        blockAllWebBrowsing: Bool = false,
        appSelectionEncoded: Data? = nil,
        socialCategoryOverlayEncoded: Data? = nil,
        categoryOverlays: CategoryOverlayPayload? = nil,
        appSelectionItemCount: Int = 0
    ) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.modifiedAt = modifiedAt
        self.webDomains = webDomains
        self.blockAllWebBrowsing = blockAllWebBrowsing
        self.appSelectionEncoded = appSelectionEncoded
        self.socialCategoryOverlayEncoded = socialCategoryOverlayEncoded
        self.categoryOverlays = categoryOverlays
        self.appSelectionItemCount = appSelectionItemCount
    }

    /// 列表副標題：簡述封鎖範圍。
    var summarySubtitle: String {
        var segments: [String] = []
        if appSelectionItemCount > 0 {
            segments.append(String(format: L10n.t("summary_app_items"), appSelectionItemCount))
        }
        if !webDomains.isEmpty {
            segments.append(String(format: L10n.t("summary_sites_count"), webDomains.count))
        }
        if blockAllWebBrowsing {
            segments.append(L10n.t("summary_block_all_web"))
        }
        if segments.isEmpty {
            return L10n.t("summary_not_configured")
        }
        return segments.joined(separator: " · ")
    }
    
}

enum WebDomainNormalizer {
    /// 將輸入轉成主機名形式；無效則回傳 nil。
    static func normalize(_ raw: String) -> String? {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty else { return nil }

        let lower = s.lowercased()
        if !lower.hasPrefix("http://"), !lower.hasPrefix("https://") {
            s = "https://\(s)"
        }
        if let url = URL(string: s), let host = url.host?.lowercased() {
            return stripWWW(host)
        }

        let lowered = s.lowercased()
        if let slash = lowered.firstIndex(of: "/") {
            let path = String(lowered[..<slash])
            if let url = URL(string: "https://\(path)"), let host = url.host {
                return stripWWW(host.lowercased())
            }
        }

        let cleaned = lowered.replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
        let hostOnly = cleaned.split(separator: "/").first.map(String.init) ?? cleaned
        return stripWWW(hostOnly).isEmpty ? nil : stripWWW(hostOnly)
    }

    private static func stripWWW(_ host: String) -> String {
        if host.hasPrefix("www.") {
            return String(host.dropFirst(4))
        }
        return host
    }
}
