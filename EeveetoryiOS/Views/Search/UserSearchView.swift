// Views/Search/UserSearchView.swift
// Eeveetory — Trainer / User Search + Public Catalog View

import SwiftUI

struct UserSearchView: View {
    @State private var query     = ""
    @State private var users:    [SearchedUser] = []
    @State private var loading   = false
    @State private var error     = ""
    @State private var searched  = false
    @State private var searchTask: Task<Void, Never>? = nil

    var body: some View {
        ZStack {
            Color.evBg.ignoresSafeArea()
            VStack(spacing: 0) {
                // Search bar
                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(Color.evMuted)
                    TextField("Search trainers by username...", text: $query)
                        .foregroundStyle(.white)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .tint(.evPurple)
                        .onChange(of: query) { _, _ in handleQueryChange() }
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
                .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 12)

                ErrorBanner(message: error).padding(.horizontal, 16)

                if loading {
                    Spacer()
                    ProgressView().tint(.evPurple)
                    Spacer()
                } else if !searched {
                    VStack(spacing: 12) {
                        Spacer()
                        Text("👥").font(.system(size: 48))
                        Text("Find Trainers")
                            .font(.system(size: 18, weight: .bold)).foregroundStyle(.white)
                        Text("Search for other trainers and view their public catalogs")
                            .font(.system(size: 13)).foregroundStyle(Color.evSubtext)
                            .multilineTextAlignment(.center)
                        Spacer()
                    }
                    .padding(.horizontal, 40)
                } else if users.isEmpty {
                    VStack(spacing: 12) {
                        Spacer()
                        Text("😕").font(.system(size: 48))
                        Text("No trainers found")
                            .font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                        Spacer()
                    }
                } else {
                    List(users) { user in
                        NavigationLink(destination: UserCatalogView(username: user.username)) {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(Color.evPurple.opacity(0.2))
                                        .frame(width: 44, height: 44)
                                        .overlay(Circle().stroke(Color.evPurple.opacity(0.4), lineWidth: 1.5))
                                    Text(String(user.username.prefix(1)).uppercased())
                                        .font(.system(size: 18, weight: .black))
                                        .foregroundStyle(Color.evPurple)
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(user.username)
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(.white)
                                    let vis = user.catalog_visibility ?? "private"
                                    Label(vis == "public" ? "Public catalog" : "Private catalog",
                                          systemImage: vis == "public" ? "globe" : "lock")
                                        .font(.system(size: 11))
                                        .foregroundStyle(vis == "public" ? Color.evGreen : Color.evMuted)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .listRowBackground(Color.evCard)
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
        }
        .navigationTitle("Find Trainers")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }

    func handleQueryChange() {
        searchTask?.cancel()
        let q = query.trimmingCharacters(in: .whitespaces)
        guard q.count >= 2 else { users = []; searched = false; return }
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 500_000_000)
            guard !Task.isCancelled else { return }
            loading = true
            do {
                let found = try await AuthService.shared.searchUsers(query: q)
                await MainActor.run { users = found; searched = true }
            } catch {
                await MainActor.run { self.error = error.localizedDescription; searched = true }
            }
            await MainActor.run { loading = false }
        }
    }
}

// ── User Catalog View ─────────────────────────────────────────────────────────

struct UserCatalogView: View {
    let username: String
    @EnvironmentObject var appState: AppState
    @State private var catalog: CatalogResponse? = nil
    @State private var loading = true
    @State private var error   = ""
    // For "message about this card" flow
    @State private var composeCard: CardRef? = nil
    @State private var showCompose = false

    let columns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        ZStack {
            Color.evBg.ignoresSafeArea()
            if loading {
                ProgressView().tint(.evPurple).scaleEffect(1.5)
            } else if !error.isEmpty {
                VStack(spacing: 12) {
                    Text("😕").font(.system(size: 48))
                    Text(error)
                        .font(.system(size: 14)).foregroundStyle(Color.evSubtext)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 40)
            } else if let cat = catalog {
                if cat.catalog_visibility == "private" {
                    VStack(spacing: 12) {
                        Text("🔒").font(.system(size: 48))
                        Text("Private Catalog")
                            .font(.system(size: 20, weight: .black)).foregroundStyle(.white)
                        Text("\(username)'s catalog is private.")
                            .font(.system(size: 14)).foregroundStyle(Color.evSubtext)
                    }
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            // Stats
                            HStack {
                                StatChip(label: "Unique",  value: "\(cat.stats.unique_cards)")
                                StatChip(label: "Total",   value: "\(cat.stats.total_cards)")
                                StatChip(label: "Sets",    value: "\(cat.stats.total_sets)")
                                if let cost = cat.stats.total_cost {
                                    StatChip(label: "Value", value: cost, color: .evGreen)
                                }
                            }
                            .padding(.horizontal, 16)

                            if cat.cards.isEmpty {
                                Text("No cards in this catalog yet.")
                                    .font(.system(size: 14)).foregroundStyle(Color.evSubtext)
                                    .padding(.horizontal, 16)
                            } else {
                                HStack {
                                    Text("\(cat.cards.count) cards")
                                        .font(.system(size: 12)).foregroundStyle(Color.evSubtext)
                                    Spacer()
                                    Text("Tap a card to message about it")
                                        .font(.system(size: 11)).foregroundStyle(Color.evMuted)
                                }
                                .padding(.horizontal, 16)

                                LazyVGrid(columns: columns, spacing: 12) {
                                    ForEach(cat.cards) { card in
                                        CatalogCardTile(card: card)
                                            .onTapGesture {
                                                composeCard = CardRef(
                                                    card_id:   card.set_id + "-" + card.card_num,
                                                    card_name: card.card_name ?? card.pokeTCG_query,
                                                    set_name:  card.set_name ?? "",
                                                    image_url: card.image_small ?? "",
                                                    number:    card.card_num
                                                )
                                                showCompose = true
                                            }
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.bottom, 60)
                            }
                        }
                        .padding(.top, 16)
                    }
                }
            }
        }
        .navigationTitle("@\(username)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .task { await loadCatalog() }
        .sheet(isPresented: $showCompose) {
            // Pre-filled compose to this catalog owner with card attached
            if let ref = composeCard {
                CatalogMessageComposeView(recipientUsername: username, preAttachedCard: ref)
                    .environmentObject(appState)
            }
        }
    }

    func loadCatalog() async {
        loading = true
        do {
            catalog = try await CatalogService.shared.fetchUserCatalog(username: username)
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }
}

// Compose sheet pre-filled with a recipient + card from their catalog
struct CatalogMessageComposeView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    let recipientUsername: String
    let preAttachedCard: CardRef

    @State private var messageText = ""
    @State private var sending     = false
    @State private var error       = ""

    var body: some View {
        NavigationStack {
            ZStack {
                Color.evBg.ignoresSafeArea()
                VStack(spacing: 0) {
                    // To: header
                    HStack {
                        Text("To:").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.evSubtext)
                        Text(recipientUsername)
                            .font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                        Spacer()
                    }
                    .padding(.horizontal, 16).padding(.vertical, 14)
                    .background(Color.evCard)
                    .overlay(Rectangle().frame(height: 1).foregroundStyle(Color.evBorder), alignment: .bottom)

                    // Card preview
                    HStack(spacing: 12) {
                        if !preAttachedCard.image_url.isEmpty {
                            AsyncImage(url: URL(string: preAttachedCard.image_url)) { img in
                                img.resizable().aspectRatio(contentMode: .fit)
                            } placeholder: { Color.evCard }
                            .frame(width: 36, height: 50).cornerRadius(6)
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text("🃏 " + preAttachedCard.card_name)
                                .font(.system(size: 13, weight: .semibold)).foregroundStyle(.white).lineLimit(1)
                            Text(preAttachedCard.set_name)
                                .font(.system(size: 11)).foregroundStyle(Color.evSubtext)
                        }
                        Spacer()
                        Image(systemName: "paperclip")
                            .foregroundStyle(Color.evPurple).font(.system(size: 14))
                    }
                    .padding(12)
                    .background(Color.evCard.opacity(0.6))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.evBorder, lineWidth: 1))
                    .cornerRadius(10)
                    .padding(.horizontal, 16).padding(.top, 12)

                    ErrorBanner(message: error).padding(.horizontal, 16).padding(.top, 8)

                    // Message input
                    ZStack(alignment: .topLeading) {
                        if messageText.isEmpty {
                            Text("Write a message about this card...")
                                .font(.system(size: 15)).foregroundStyle(Color.evMuted)
                                .padding(16)
                        }
                        TextEditor(text: $messageText)
                            .font(.system(size: 15)).foregroundStyle(.white)
                            .scrollContentBackground(.hidden)
                            .padding(10)
                            .frame(minHeight: 120)
                    }
                    .background(Color.evCard)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.evBorder, lineWidth: 1.5))
                    .cornerRadius(12)
                    .padding(.horizontal, 16).padding(.top, 16)

                    Spacer()

                    EVButton(title: "Send Message", loading: sending) {
                        Task { await send() }
                    }
                    .padding(.horizontal, 16).padding(.bottom, 20)
                    .disabled(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .navigationTitle("Message @\(recipientUsername)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }.foregroundStyle(Color.evSubtext)
                }
            }
        }
    }

    @MainActor
    func send() async {
        let text = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        sending = true
        error   = ""
        do {
            try await MessagesService.shared.sendMessage(
                receiverUsername: recipientUsername,
                text: text,
                cardRef: preAttachedCard)
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
        sending = false
    }
}

struct CatalogCardTile: View {
    let card: CatalogCard
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let img = card.image_small, !img.isEmpty {
                CachedAsyncImage(url: img)
                    .frame(maxWidth: .infinity).frame(height: 140)
                    .clipped()
            } else {
                Color.evCard.frame(maxWidth: .infinity).frame(height: 140)
                    .overlay(Text("🃏").font(.title))
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(card.card_name ?? card.pokeTCG_query)
                    .font(.system(size: 12, weight: .bold)).foregroundStyle(.white).lineLimit(1)
                Text(card.set_name ?? "").font(.system(size: 10)).foregroundStyle(Color.evSubtext).lineLimit(1)
                HStack {
                    Text("×\(card.quantity)")
                        .font(.system(size: 10, weight: .semibold)).foregroundStyle(Color.evPurple)
                    Spacer()
                    if let mp = card.market_price, mp > 0 {
                        Text("$\(mp, specifier: "%.2f")")
                            .font(.system(size: 10, weight: .semibold)).foregroundStyle(Color.evGreen)
                    }
                }
            }
            .padding(8)
        }
        .background(Color.evCard)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.evBorder, lineWidth: 1))
        .cornerRadius(12)
        // Subtle tap indicator
        .contentShape(Rectangle())
    }
}
