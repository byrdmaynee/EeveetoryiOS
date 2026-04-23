// Views/Collection/CollectionView.swift
// Eeveetory — Collection Tab

import SwiftUI

struct CollectionView: View {
    @EnvironmentObject var store: CollectionStore
    @State private var syncing   = false
    @State private var showSort  = false
    @State private var showFilter = false

    let columns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                Color.evBg.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Header
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("My Collection")
                                .font(.system(size: 26, weight: .black))
                                .foregroundStyle(.white)
                            Text(syncing ? "⟳ Syncing..." : "\(store.items.count) unique cards")
                                .font(.system(size: 13))
                                .foregroundStyle(Color.evSubtext)
                        }
                        Spacer()
                        NavigationLink(destination: AddCardManualView()) {
                            Text("+ Add")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 16).padding(.vertical, 9)
                                .background(Color.evPurple)
                                .cornerRadius(10)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 12)

                    // Search bar
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(Color.evMuted)
                        TextField("Search your collection...", text: $store.searchQuery)
                            .foregroundStyle(.white)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .tint(.evPurple)
                        if !store.searchQuery.isEmpty {
                            Button { store.searchQuery = "" } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(Color.evMuted)
                            }
                        }
                    }
                    .padding(.horizontal, 14).padding(.vertical, 11)
                    .background(Color.evCard)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.evBorder, lineWidth: 1.5))
                    .cornerRadius(12)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)

                    if !store.items.isEmpty {
                        // Stats
                        CollectionStatsBar()
                        // Filter/sort bar
                        FilterSortBar(showSort: $showSort)
                    }

                    // Content
                    if store.items.isEmpty {
                        emptyState
                    } else if store.filteredItems.isEmpty {
                        noResultsState
                    } else {
                        ScrollView {
                            LazyVGrid(columns: columns, spacing: 12) {
                                ForEach(store.filteredItems) { card in
                                    NavigationLink(destination: CardDetailView(card: card)) {
                                        CardTileView(card: card)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.bottom, 100)
                        }
                        .refreshable { await syncFromServer() }
                    }
                }
            }
            .navigationBarHidden(true)
        }
        .task { await syncFromServer() }
    }

    // ── Empty state ───────────────────────────────────────────────────────────

    var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Text("🦊").font(.system(size: 64))
            Text("No cards yet")
                .font(.system(size: 22, weight: .black)).foregroundStyle(.white)
            Text("Tap + Add to scan or search for your first card")
                .font(.system(size: 14)).foregroundStyle(Color.evSubtext)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .padding(.horizontal, 40)
    }

    var noResultsState: some View {
        VStack { Spacer()
            Text("No cards match your search")
                .font(.system(size: 14)).foregroundStyle(Color.evSubtext)
            Spacer()
        }
    }

    // ── Sync ──────────────────────────────────────────────────────────────────

    @MainActor
    func syncFromServer() async {
        syncing = true
        do {
            let cards = try await BackupService.shared.pullBackup()
            store.items = cards
            store.save()
        } catch {
            // silent — offline tolerance
        }
        syncing = false
    }
}

// ── Stats bar ─────────────────────────────────────────────────────────────────

struct CollectionStatsBar: View {
    @EnvironmentObject var store: CollectionStore

    var body: some View {
        HStack {
            StatChip(label: "Unique",  value: "\(store.items.count)")
            StatChip(label: "Total",   value: "\(store.totalCards)")
            StatChip(label: "Value",   value: "$\(String(format: "%.0f", store.totalValue))", color: .evGreen)
            StatChip(label: "Spent",   value: "$\(String(format: "%.0f", store.totalCost))",  color: .evYellow)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
    }
}

struct StatChip: View {
    let label: String
    let value: String
    var color: Color = .white
    var body: some View {
        VStack(spacing: 2) {
            Text(value).font(.system(size: 15, weight: .black)).foregroundStyle(color)
            Text(label).font(.system(size: 10)).foregroundStyle(Color.evSubtext)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color.evCard)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.evBorder, lineWidth: 1))
        .cornerRadius(8)
    }
}

// ── Filter / Sort bar ─────────────────────────────────────────────────────────

struct FilterSortBar: View {
    @EnvironmentObject var store: CollectionStore
    @Binding var showSort: Bool

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                // Type filters
                ForEach(CollectionStore.FilterType.allCases, id: \.self) { f in
                    FilterChip(label: f.label, active: store.filterType == f) {
                        store.filterType = f
                    }
                }

                Divider().frame(height: 20).foregroundStyle(Color.evBorder)

                // Sort
                Menu {
                    ForEach(CollectionStore.SortKey.allCases, id: \.self) { key in
                        Button(key.label) { store.sortBy = key }
                    }
                    Divider()
                    Button("↑ Ascending")  { store.sortDir = .asc }
                    Button("↓ Descending") { store.sortDir = .desc }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.up.arrow.down")
                        Text(store.sortBy.label)
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.evPurple)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(Color.evPurple.opacity(0.15))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.evPurple.opacity(0.4), lineWidth: 1))
                    .cornerRadius(8)
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.bottom, 10)
    }
}

struct FilterChip: View {
    let label: String
    let active: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(active ? .white : Color.evSubtext)
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(active ? Color.evPurple : Color.evCard)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(active ? Color.evPurple : Color.evBorder, lineWidth: 1.5))
                .cornerRadius(8)
        }
    }
}

// ── Card tile ─────────────────────────────────────────────────────────────────

struct CardTileView: View {
    let card: CollectionCard
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Card image
            ZStack(alignment: .topLeading) {
                CachedAsyncImage(url: card.image_large.isEmpty ? card.image_small : card.image_large)
                    .frame(maxWidth: .infinity)
                    .frame(height: 160)
                    .clipped()

                if card.foil {
                    Text("✨")
                        .font(.system(size: 14))
                        .padding(4)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(card.card_name)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(card.set_name)
                    .font(.system(size: 10))
                    .foregroundStyle(Color.evSubtext)
                    .lineLimit(1)
                HStack {
                    if card.type == .graded, let grader = card.grader, let grade = card.grade {
                        Text("\(grader.rawValue) \(grade, specifier: "%.1f")")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Color(hex: grader.color))
                    } else {
                        Text(card.condition.rawValue)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Color(hex: card.condition.color))
                    }
                    Spacer()
                    if let mp = card.market_price, mp > 0 {
                        Text("$\(mp, specifier: "%.2f")")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Color.evGreen)
                    }
                }
            }
            .padding(8)
        }
        .background(Color.evCard)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.evBorder, lineWidth: 1))
        .cornerRadius(12)
    }
}

// Placeholder for manual add without camera (navigated to from + Add button)
struct AddCardManualView: View {
    var body: some View {
        SearchView(isAddMode: true)
    }
}
