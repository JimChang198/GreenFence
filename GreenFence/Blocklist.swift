import Foundation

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
        appSelectionItemCount: Int = 0
    ) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.modifiedAt = modifiedAt
        self.webDomains = webDomains
        self.blockAllWebBrowsing = blockAllWebBrowsing
        self.appSelectionEncoded = appSelectionEncoded
        self.appSelectionItemCount = appSelectionItemCount
    }

    /// 列表副標題：簡述封鎖範圍。
    var summarySubtitle: String {
        var segments: [String] = []
        if appSelectionItemCount > 0 {
            segments.append("App／類別 \(appSelectionItemCount) 項")
        }
        if !webDomains.isEmpty {
            segments.append("網站 \(webDomains.count) 個")
        }
        if blockAllWebBrowsing {
            segments.append("封鎖所有瀏覽")
        }
        if segments.isEmpty {
            return "尚未設定封鎖項目"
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
