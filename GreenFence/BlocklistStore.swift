import Foundation
import SwiftUI

@MainActor
final class BlocklistStore: ObservableObject {
    @Published private(set) var blocklists: [Blocklist] = []

    private let storageKey = "GreenFence.blocklists.v1"

    init() {
        load()
    }

    func blocklist(id: UUID) -> Blocklist? {
        blocklists.first { $0.id == id }
    }

    func add(_ blocklist: Blocklist) {
        var list = blocklists
        list.append(blocklist)
        list.sort { $0.modifiedAt > $1.modifiedAt }
        blocklists = list
        persist()
    }

    func update(_ blocklist: Blocklist) {
        guard let index = blocklists.firstIndex(where: { $0.id == blocklist.id }) else { return }
        var list = blocklists
        list[index] = blocklist
        list.sort { $0.modifiedAt > $1.modifiedAt }
        blocklists = list
        persist()
    }

    func delete(id: UUID) {
        blocklists.removeAll { $0.id == id }
        persist()
    }

    func delete(at offsets: IndexSet) {
        let ids = offsets.map { blocklists[$0].id }
        blocklists.removeAll { ids.contains($0.id) }
        persist()
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([Blocklist].self, from: data) else {
            blocklists = []
            return
        }
        blocklists = decoded.sorted { $0.modifiedAt > $1.modifiedAt }
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(blocklists) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }
}
