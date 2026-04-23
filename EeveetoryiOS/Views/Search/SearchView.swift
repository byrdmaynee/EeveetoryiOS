// Views/Search/SearchView.swift
// Eeveetory — PokéTCG Card Search Tab

import SwiftUI

struct SearchView: View {
    var isAddMode: Bool = false   // when true, tapping a card opens AddCardView

    @State private var query      = ""
    @State private var results:   [PokeTCGCard] = []
    @State private var loading    = false
    @State private var searched   = false
    @State private var error      = ""
    @State private var page       = 1
    @State private var total      = 0
    @State private var loadingMore = false
    @State private var selectedCard: PokeTCGCard? = nil
    @State private var searchTask: Task<Void, Never>? = nil

    var body: some View {
        NavigationStack {
            ZStack {
                Color.evBg.ignoresSafeArea()
                VStack(spacing: 0) {
                    // Header
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Search Cards")
                                .font(.system(size: 26, weight: .black)).foregroundStyle(.white)
                            Text("Find any card to add to your collection")
                                .font(.system(size: 13)).foregroundStyle(Color.evSubtext)
                        }
                        Spacer()
                        NavigationLink(destination: UserSearchView()) {
                            Label("Trainers", systemImage: "person.2")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(Color.evPurple)
                                .padding(.horizontal, 12).padding(.vertical, 7)
                                .background(Color.evPurple.opacity(0.15))
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.evPurple.opacity(0.4), lineWidth: 1))
                                .cornerRadius(10)
                        }
                    }
                    .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 12)

                    // Search bar
                    HStack {
                        Image(systemName: "magnifyingglass").foregroundStyle(Color.evMuted)
                        TextField("Card name, e.g. Charizard...", text: $query)
                            .foregroundStyle(.white)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .tint(.evPurple)
                            .onChange(of: query) { _, _ in handleQueryChange() }
                            .onSubmit { doSearch(query, page: 1) }
                        if !query.isEmpty {
                            Button { query = "" } label: {
                                Image(systemName: "xmark.circle.fill").foregroundStyle(Color.evMuted)
                            }
                        }
                    }
                    .padding(.horizontal, 14).padding(.vertical, 11)
                    .background(Color.evCard)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.evBorder, lineWidth: 1.5))
                    .cornerRadius(12)
                    .padding(.horizontal, 16).padding(.bottom, 12)

                    ErrorBanner(message: error).padding(.horizontal, 16)

                    // Content
                    if loading {
                        Spacer()
                        ProgressView().tint(.evPurple).scaleEffect(1.5)
                        Text("Searching PokéTCG database...")
                            .font(.system(size: 13)).foregroundStyle(Color.evSubtext)
                            .padding(.top, 12)
                        Spacer()
                    } else if !searched {
                        emptyPrompt
                    } else if results.isEmpty {
                        noResultsView
                    } else {
                        Text("\(total) results for \"\(query)\"")
                            .font(.system(size: 12)).foregroundStyle(Color.evSubtext)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 16).padding(.bottom, 4)

                        ScrollView {
                            LazyVStack(spacing: 10) {
                                ForEach(results) { card in
                                    SearchResultRow(card: card) {
                                        selectedCard = card
                                    }
                                }
                                if loadingMore {
                                    ProgressView().tint(.evPurple).padding()
                                } else if results.count < total {
                                    Button("Load more") { loadMore() }
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(Color.evPurple)
                                        .padding(.vertical, 14)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.bottom, 100)
                        }
                        .onScrolledToBottom { loadMore() }
                    }
                }
            }
            .navigationBarHidden(true)
            .fullScreenCover(item: $selectedCard) { card in
                NavigationStack {
                    AddCardView(pokeTCGCard: card)
                }
            }
        }
    }

    var emptyPrompt: some View {
        VStack(spacing: 12) {
            Spacer()
            Text("🔍").font(.system(size: 48))
            Text("Search over 20,000 cards")
                .font(.system(size: 18, weight: .bold)).foregroundStyle(.white)
            Text("Type a card name above to get started")
                .font(.system(size: 13)).foregroundStyle(Color.evSubtext)
            Spacer()
        }
    }

    var noResultsView: some View {
        VStack(spacing: 12) {
            Spacer()
            Text("😕").font(.system(size: 48))
            Text("No cards found")
                .font(.system(size: 18, weight: .bold)).foregroundStyle(.white)
            Text("Try a different name or check spelling")
                .font(.system(size: 13)).foregroundStyle(Color.evSubtext)
            Spacer()
        }
    }

    // ── Search logic ──────────────────────────────────────────────────────────

    func handleQueryChange() {
        searchTask?.cancel()
        searched = false
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else {
            results = []; return
        }
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 600_000_000)
            guard !Task.isCancelled else { return }
            doSearch(query, page: 1)
        }
    }

    func doSearch(_ q: String, page: Int, append: Bool = false) {
        guard !q.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        if page == 1 { loading = true } else { loadingMore = true }
        error = ""
        Task {
            do {
                let (cards, t) = try await PokeTCGService.shared.searchCards(
                    query: "name:\"\(q)*\"", page: page, pageSize: 20
                )
                await MainActor.run {
                    results = append ? results + cards : cards
                    total   = t
                    self.page = page
                    searched = true
                }
            } catch {
                await MainActor.run { self.error = "Search failed. Check your connection." }
            }
            await MainActor.run { loading = false; loadingMore = false }
        }
    }

    func loadMore() {
        guard !loadingMore, results.count < total else { return }
        doSearch(query, page: page + 1, append: true)
    }
}

// ── Result Row ────────────────────────────────────────────────────────────────

struct SearchResultRow: View {
    let card: PokeTCGCard
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                AsyncImage(url: URL(string: card.images?.small ?? "")) { img in
                    img.resizable().aspectRatio(contentMode: .fit)
                } placeholder: {
                    Color.evCard.overlay(Text("🃏").font(.title2))
                }
                .frame(width: 56, height: 78)
                .cornerRadius(6)

                VStack(alignment: .leading, spacing: 3) {
                    Text(card.name)
                        .font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                        .lineLimit(1)
                    Text("\(card.set.name) · #\(card.number)")
                        .font(.system(size: 11)).foregroundStyle(Color.evSubtext)
                        .lineLimit(1)
                    HStack(spacing: 8) {
                        if let rarity = card.rarity { RarityBadge(rarity: rarity) }
                        if let price = card.marketPrice() {
                            Text("$\(price, specifier: "%.2f")")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Color.evGreen)
                        }
                    }
                }

                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.evPurple)
            }
            .padding(10)
            .background(Color.evCard)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.evBorder, lineWidth: 1))
            .cornerRadius(12)
        }
        .buttonStyle(.plain)
    }
}

// ── Scroll-to-bottom helper ───────────────────────────────────────────────────

extension View {
    func onScrolledToBottom(perform action: @escaping () -> Void) -> some View {
        self.background(
            GeometryReader { geo in
                Color.clear.preference(
                    key: ScrollOffsetKey.self,
                    value: geo.frame(in: .named("scroll")).maxY
                )
            }
        )
        .onPreferenceChange(ScrollOffsetKey.self) { maxY in
            // approximate bottom detection
            if maxY < UIScreen.main.bounds.height + 200 { action() }
        }
    }
}

struct ScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}
