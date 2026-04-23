// Views/Messages/ThreadView.swift
// Eeveetory — Message Thread + New Message View

import SwiftUI

struct ThreadView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var store:    CollectionStore
    let userId:   Int
    let username: String

    @State private var messages:   [Message] = []
    @State private var loading     = true
    @State private var error       = ""
    @State private var messageText = ""
    @State private var sending     = false
    @State private var pollTimer:  Timer? = nil
    @State private var showCardPicker = false
    @State private var attachedCard: CardRef? = nil

    var body: some View {
        ZStack {
            Color.evBg.ignoresSafeArea()
            VStack(spacing: 0) {
                if loading {
                    Spacer()
                    ProgressView().tint(.evPurple)
                    Spacer()
                } else {
                    // Messages list
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(spacing: 12) {
                                ForEach(messages) { msg in
                                    MessageBubble(msg: msg,
                                                  isMe: msg.sender_id == appState.currentUser?.id)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .id("bottom")
                        }
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                withAnimation { proxy.scrollTo("bottom", anchor: .bottom) }
                            }
                        }
                        .onChange(of: messages.count) { _, _ in
                            withAnimation { proxy.scrollTo("bottom", anchor: .bottom) }
                        }
                    }

                    // Attached card preview
                    if let card = attachedCard {
                        HStack(spacing: 10) {
                            AsyncImage(url: URL(string: card.image_url)) { img in
                                img.resizable().aspectRatio(contentMode: .fit)
                            } placeholder: { Color.evCard }
                            .frame(width: 30, height: 42).cornerRadius(4)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(card.card_name).font(.system(size: 12, weight: .semibold)).foregroundStyle(.white).lineLimit(1)
                                Text(card.set_name).font(.system(size: 10)).foregroundStyle(Color.evSubtext)
                            }
                            Spacer()
                            Button { attachedCard = nil } label: {
                                Image(systemName: "xmark.circle.fill").foregroundStyle(Color.evMuted)
                            }
                        }
                        .padding(10)
                        .background(Color.evCard)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.evBorder, lineWidth: 1))
                        .cornerRadius(10)
                        .padding(.horizontal, 12).padding(.top, 4)
                    }

                    // Input bar
                    HStack(spacing: 8) {
                        Button {
                            showCardPicker = true
                        } label: {
                            Image(systemName: "square.on.circle")
                                .font(.system(size: 22))
                                .foregroundStyle(attachedCard != nil ? Color.evPurple : Color.evSubtext)
                        }

                        TextField("Message...", text: $messageText, axis: .vertical)
                            .foregroundStyle(.white)
                            .tint(.evPurple)
                            .padding(.horizontal, 14).padding(.vertical, 10)
                            .background(Color.evCard)
                            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.evBorder, lineWidth: 1.5))
                            .cornerRadius(20)
                            .lineLimit(4)

                        Button {
                            Task { await sendMessage() }
                        } label: {
                            Image(systemName: sending ? "clock" : "paperplane.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(!messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                                 ? Color.evPurple : Color.evMuted)
                        }
                        .disabled(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || sending)
                    }
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(Color.evCard.ignoresSafeArea(edges: .bottom))
                }
            }
        }
        .navigationTitle(username)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .task { await loadThread(); startPolling() }
        .onDisappear { stopPolling() }
        .sheet(isPresented: $showCardPicker) {
            CardPickerSheet(recipientUsername: username) { cardRef in
                attachedCard = cardRef
                showCardPicker = false
            }
            .environmentObject(store)
        }
    }

    // ── Data ──────────────────────────────────────────────────────────────────

    @MainActor
    func loadThread() async {
        do {
            let resp = try await MessagesService.shared.fetchThread(userId: userId)
            messages = resp.messages
            error    = ""
            try? await MessagesService.shared.markRead(userId: userId)
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }

    @MainActor
    func sendMessage() async {
        let text = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        sending = true
        messageText = ""
        let cardRef = attachedCard
        attachedCard = nil
        do {
            try await MessagesService.shared.sendMessage(
                receiverUsername: username, text: text, cardRef: cardRef)
            await loadThread()
        } catch {
            // restore text on error
            messageText = text
        }
        sending = false
    }

    func startPolling() {
        pollTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { _ in
            Task { await loadThread() }
        }
    }
    func stopPolling() { pollTimer?.invalidate(); pollTimer = nil }
}

// ── Message bubble ────────────────────────────────────────────────────────────

struct MessageBubble: View {
    let msg: Message
    let isMe: Bool

    var body: some View {
        HStack {
            if isMe { Spacer(minLength: 60) }
            VStack(alignment: isMe ? .trailing : .leading, spacing: 4) {
                if let cr = msg.card_ref {
                    HStack(spacing: 8) {
                        if !isMe {
                            AsyncImage(url: URL(string: cr.image_url)) { img in
                                img.resizable().aspectRatio(contentMode: .fit)
                            } placeholder: { Color.evCard }
                            .frame(width: 30, height: 42).cornerRadius(4)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("🃏 \(cr.card_name)")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(isMe ? .white : Color.evPurple)
                                .lineLimit(1)
                            Text(cr.set_name)
                                .font(.system(size: 10))
                                .foregroundStyle(isMe ? Color.white.opacity(0.7) : Color.evSubtext)
                        }
                        if isMe {
                            AsyncImage(url: URL(string: cr.image_url)) { img in
                                img.resizable().aspectRatio(contentMode: .fit)
                            } placeholder: { Color.evCard }
                            .frame(width: 30, height: 42).cornerRadius(4)
                        }
                    }
                    .padding(8)
                    .background(isMe ? Color.evPurple.opacity(0.3) : Color.evCard)
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(
                        isMe ? Color.evPurple.opacity(0.5) : Color.evBorder, lineWidth: 1))
                    .cornerRadius(10)
                }

                if !msg.text.isEmpty {
                    Text(msg.text)
                        .font(.system(size: 14))
                        .foregroundStyle(isMe ? .white : .white)
                        .padding(.horizontal, 14).padding(.vertical, 10)
                        .background(isMe ? Color.evPurple : Color.evCard)
                        .cornerRadius(18)
                }

                Text(MessagesService.formatMessageTime(msg.created_at))
                    .font(.system(size: 10)).foregroundStyle(Color.evMuted)
            }
            if !isMe { Spacer(minLength: 60) }
        }
    }
}

// ── New Message Sheet ─────────────────────────────────────────────────────────

struct NewMessageView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    @State private var recipientSearch = ""
    @State private var users:           [SearchedUser] = []
    @State private var searching        = false
    @State private var searchTask:      Task<Void, Never>? = nil
    @State private var selectedUser:    SearchedUser? = nil
    @State private var messageText      = ""
    @State private var sending          = false
    @State private var error            = ""

    var body: some View {
        NavigationStack {
            ZStack {
                Color.evBg.ignoresSafeArea()
                VStack(spacing: 0) {
                    // Recipient search
                    HStack {
                        Text("To:").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.evSubtext)
                        if let user = selectedUser {
                            HStack(spacing: 6) {
                                Text(user.username)
                                    .font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
                                Button { selectedUser = nil; recipientSearch = "" } label: {
                                    Image(systemName: "xmark.circle.fill").foregroundStyle(Color.evMuted)
                                }
                            }
                        } else {
                            TextField("Search username...", text: $recipientSearch)
                                .foregroundStyle(.white).tint(.evPurple)
                                .autocorrectionDisabled().textInputAutocapitalization(.never)
                                .onChange(of: recipientSearch) { _, _ in searchUsers() }
                        }
                    }
                    .padding(.horizontal, 16).padding(.vertical, 14)
                    .background(Color.evCard)
                    .overlay(Rectangle().frame(height: 1).foregroundStyle(Color.evBorder), alignment: .bottom)

                    if !users.isEmpty && selectedUser == nil {
                        List(users) { user in
                            Button {
                                selectedUser     = user
                                recipientSearch  = ""
                                users            = []
                            } label: {
                                HStack(spacing: 10) {
                                    ZStack {
                                        Circle().fill(Color.evPurple.opacity(0.2)).frame(width: 34, height: 34)
                                        Text(String(user.username.prefix(1)).uppercased())
                                            .font(.system(size: 14, weight: .black)).foregroundStyle(Color.evPurple)
                                    }
                                    Text(user.username).font(.system(size: 14)).foregroundStyle(.white)
                                }
                            }
                            .listRowBackground(Color.evCard)
                        }
                        .listStyle(.plain).scrollContentBackground(.hidden)
                        .frame(maxHeight: 200)
                    }

                    ErrorBanner(message: error).padding(.horizontal, 16).padding(.top, 8)

                    // Message input
                    ZStack(alignment: .topLeading) {
                        if messageText.isEmpty {
                            Text("Type a message...")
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

                    EVButton(title: "Send Message", loading: sending) { Task { await send() } }
                        .padding(.horizontal, 16).padding(.bottom, 20)
                        .disabled(selectedUser == nil || messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .navigationTitle("New Message")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }.foregroundStyle(Color.evSubtext)
                }
            }
        }
    }

    func searchUsers() {
        searchTask?.cancel()
        let q = recipientSearch.trimmingCharacters(in: .whitespaces)
        guard q.count >= 2 else { users = []; return }
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 400_000_000)
            guard !Task.isCancelled else { return }
            searching = true
            if let found = try? await AuthService.shared.searchUsers(query: q) {
                await MainActor.run { users = found }
            }
            await MainActor.run { searching = false }
        }
    }

    @MainActor
    func send() async {
        guard let user = selectedUser else { return }
        let text = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        sending = true
        error   = ""
        do {
            try await MessagesService.shared.sendMessage(receiverUsername: user.username, text: text)
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
        sending = false
    }
}

// ── Card picker sheet ─────────────────────────────────────────────────────────
// Shows the recipient's public catalog so you can reference a card they own.
// Falls back to your own collection if their catalog is private/empty.

struct CardPickerSheet: View {
    @EnvironmentObject var store: CollectionStore
    @Environment(\.dismiss) var dismiss
    let recipientUsername: String
    let onSelect: (CardRef) -> Void

    @State private var query          = ""
    @State private var remoteCatalog: [CatalogCard] = []
    @State private var loading        = true
    @State private var usingOwn       = false   // true when falling back to own collection

    // Remote catalog filtered
    var filteredRemote: [CatalogCard] {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return remoteCatalog }
        return remoteCatalog.filter {
            ($0.card_name ?? $0.pokeTCG_query).localizedCaseInsensitiveContains(query)
        }
    }

    // Own collection filtered (fallback)
    var filteredOwn: [CollectionCard] {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return store.items }
        return store.items.filter { $0.card_name.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.evBg.ignoresSafeArea()
                VStack(spacing: 0) {
                    // Source label
                    HStack {
                        Image(systemName: usingOwn ? "person.fill" : "person.2.fill")
                            .foregroundStyle(Color.evPurple)
                            .font(.system(size: 11))
                        Text(usingOwn ? "Your collection" : "@\(recipientUsername)'s catalog")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.evSubtext)
                        Spacer()
                    }
                    .padding(.horizontal, 16).padding(.top, 10).padding(.bottom, 4)

                    HStack {
                        Image(systemName: "magnifyingglass").foregroundStyle(Color.evMuted)
                        TextField("Search cards...", text: $query)
                            .foregroundStyle(.white).tint(.evPurple)
                            .autocorrectionDisabled().textInputAutocapitalization(.never)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 11)
                    .background(Color.evCard)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.evBorder, lineWidth: 1.5))
                    .cornerRadius(12)
                    .padding(.horizontal, 16).padding(.vertical, 8)

                    if loading {
                        Spacer()
                        ProgressView().tint(.evPurple)
                        Spacer()
                    } else if usingOwn {
                        // Own collection rows
                        List(filteredOwn) { card in
                            Button {
                                onSelect(CardRef(card_id:   card.card_id,
                                                 card_name: card.card_name,
                                                 set_name:  card.set_name,
                                                 image_url: card.image_small,
                                                 number:    card.card_number))
                            } label: {
                                cardRow(image: card.image_small, name: card.card_name, set: card.set_name)
                            }
                            .listRowBackground(Color.evCard)
                        }
                        .listStyle(.plain).scrollContentBackground(.hidden)
                    } else {
                        // Recipient catalog rows
                        List(filteredRemote) { card in
                            Button {
                                onSelect(CardRef(card_id:   card.set_id + "-" + card.card_num,
                                                 card_name: card.card_name ?? card.pokeTCG_query,
                                                 set_name:  card.set_name ?? "",
                                                 image_url: card.image_small ?? "",
                                                 number:    card.card_num))
                            } label: {
                                cardRow(image: card.image_small, name: card.card_name ?? card.pokeTCG_query, set: card.set_name ?? "")
                            }
                            .listRowBackground(Color.evCard)
                        }
                        .listStyle(.plain).scrollContentBackground(.hidden)
                    }
                }
            }
            .navigationTitle("Attach a Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }.foregroundStyle(Color.evSubtext)
                }
                // Let user switch between recipient catalog and own collection
                if !usingOwn && !remoteCatalog.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("My Cards") { usingOwn = true }
                            .font(.system(size: 13)).foregroundStyle(Color.evSubtext)
                    }
                } else if usingOwn {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Their Cards") { usingOwn = false }
                            .font(.system(size: 13)).foregroundStyle(Color.evPurple)
                    }
                }
            }
            .task { await loadRecipientCatalog() }
        }
    }

    func cardRow(image: String?, name: String, set: String) -> some View {
        HStack(spacing: 10) {
            if let img = image, !img.isEmpty {
                AsyncImage(url: URL(string: img)) { i in
                    i.resizable().aspectRatio(contentMode: .fit)
                } placeholder: { Color.evCard }
                .frame(width: 36, height: 50).cornerRadius(4)
            } else {
                Color.evCard.frame(width: 36, height: 50).cornerRadius(4)
                    .overlay(Text("🃏").font(.caption))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.system(size: 13, weight: .semibold)).foregroundStyle(.white).lineLimit(1)
                Text(set).font(.system(size: 11)).foregroundStyle(Color.evSubtext).lineLimit(1)
            }
        }
    }

    func loadRecipientCatalog() async {
        do {
            let resp = try await CatalogService.shared.fetchUserCatalog(username: recipientUsername)
            if resp.catalog_visibility == "public" && !resp.cards.isEmpty {
                await MainActor.run {
                    remoteCatalog = resp.cards
                    usingOwn      = false
                }
            } else {
                await MainActor.run { usingOwn = true }
            }
        } catch {
            await MainActor.run { usingOwn = true }
        }
        await MainActor.run { loading = false }
    }
}
