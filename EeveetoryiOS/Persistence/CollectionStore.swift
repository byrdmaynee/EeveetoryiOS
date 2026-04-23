// Persistence/CollectionStore.swift
// Eeveetory — Collection Store (UserDefaults-backed, synced to server)

import Foundation
import Combine

@MainActor
class CollectionStore: ObservableObject {
    static let shared = CollectionStore()
    private init() { load() }

    @Published var items: [CollectionCard] = []
    @Published var isLoading = false

    // Filter / sort state
    @Published var searchQuery = ""
    @Published var sortBy: SortKey = .date_added
    @Published var sortDir: SortDir = .desc
    @Published var filterType: FilterType = .all

    enum SortKey: String, CaseIterable {
        case date_added, card_name, set_name, condition, cost_cents
        var label: String {
            switch self {
            case .date_added: return "Date Added"
            case .card_name:  return "Name"
            case .set_name:   return "Set"
            case .condition:  return "Condition"
            case .cost_cents: return "Cost"
            }
        }
    }
    enum SortDir { case asc, desc }
    enum FilterType: String, CaseIterable {
        case all, raw, graded
        var label: String { rawValue.capitalized }
    }

    private let storageKey = "eeveetory_collection_v2"

    // ── Persistence ───────────────────────────────────────────────────────────

    func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let saved = try? JSONDecoder().decode([CollectionCard].self, from: data)
        else { return }
        items = saved
    }

    func save() {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    func clearAll() {
        items = []
        UserDefaults.standard.removeObject(forKey: storageKey)
    }

    // ── CRUD ──────────────────────────────────────────────────────────────────

    func addCard(_ card: CollectionCard) {
        items.insert(card, at: 0)
        save()
        Task { try? await BackupService.shared.pushBackup(items) }
    }

    func updateCard(id: String, with changes: CollectionCard) {
        if let idx = items.firstIndex(where: { $0.id == id }) {
            items[idx] = changes
            save()
            Task { try? await BackupService.shared.pushBackup(items) }
        }
    }

    func removeCard(id: String) {
        items.removeAll { $0.id == id }
        save()
        Task { try? await BackupService.shared.pushBackup(items) }
    }

    // ── Computed ──────────────────────────────────────────────────────────────

    var filteredItems: [CollectionCard] {
        var result = items

        if filterType != .all {
            result = result.filter { $0.type.rawValue == filterType.rawValue }
        }

        let q = searchQuery.lowercased().trimmingCharacters(in: .whitespaces)
        if !q.isEmpty {
            result = result.filter {
                $0.card_name.lowercased().contains(q) ||
                $0.set_name.lowercased().contains(q) ||
                $0.card_number.lowercased().contains(q)
            }
        }

        result.sort { a, b in
            let less: Bool
            switch sortBy {
            case .date_added: less = a.date_added < b.date_added
            case .card_name:  less = a.card_name.lowercased() < b.card_name.lowercased()
            case .set_name:   less = a.set_name.lowercased() < b.set_name.lowercased()
            case .condition:  less = a.condition.rawValue < b.condition.rawValue
            case .cost_cents: less = a.cost_cents < b.cost_cents
            }
            return sortDir == .asc ? less : !less
        }

        return result
    }

    var totalCards: Int  { items.reduce(0) { $0 + $1.quantity } }
    var totalValue: Double { items.reduce(0) { $0 + ($1.market_price ?? 0) * Double($1.quantity) } }
    var totalCost: Double  { Double(items.reduce(0) { $0 + $1.cost_cents * $1.quantity }) / 100 }
}
