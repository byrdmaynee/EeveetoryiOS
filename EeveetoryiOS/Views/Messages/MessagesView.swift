// Views/Messages/MessagesView.swift
// Eeveetory — Messages Inbox Tab (30s polling)

import SwiftUI

struct MessagesView: View {
    @EnvironmentObject var appState: AppState
    @State private var conversations: [Conversation] = []
    @State private var loading    = true
    @State private var error      = ""
    @State private var search     = ""
    @State private var showNewMsg = false
    @State private var pollTimer: Timer? = nil

    var filtered: [Conversation] {
        guard !search.trimmingCharacters(in: .whitespaces).isEmpty else { return conversations }
        return conversations.filter { $0.other_username.localizedCaseInsensitiveContains(search) }
    }

    var totalUnread: Int { conversations.reduce(0) { $0 + $1.unread_count } }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.evBg.ignoresSafeArea()
                VStack(spacing: 0) {
                    // Header
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Messages")
                                .font(.system(size: 26, weight: .black)).foregroundStyle(.white)
                            if totalUnread > 0 {
                                Text("\(totalUnread) unread")
                                    .font(.system(size: 12)).foregroundStyle(Color.evPurple)
                            }
                        }
                        Spacer()
                        Button {
                            showNewMsg = true
                        } label: {
                            Text("+ New")
                                .font(.system(size: 13, weight: .bold)).foregroundStyle(.white)
                                .padding(.horizontal, 14).padding(.vertical, 8)
                                .background(Color.evPurple).cornerRadius(10)
                        }
                    }
                    .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 12)

                    // Search
                    HStack {
                        Image(systemName: "magnifyingglass").foregroundStyle(Color.evMuted)
                        TextField("Search conversations...", text: $search)
                            .foregroundStyle(.white)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .tint(.evPurple)
                        if !search.isEmpty {
                            Button { search = "" } label: {
                                Image(systemName: "xmark.circle.fill").foregroundStyle(Color.evMuted)
                            }
                        }
                    }
                    .padding(.horizontal, 14).padding(.vertical, 11)
                    .background(Color.evCard)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.evBorder, lineWidth: 1.5))
                    .cornerRadius(12)
                    .padding(.horizontal, 16).padding(.bottom, 12)

                    if loading {
                        Spacer()
                        ProgressView().tint(.evPurple).scaleEffect(1.5)
                        Spacer()
                    } else if !error.isEmpty {
                        errorView
                    } else if filtered.isEmpty {
                        emptyView
                    } else {
                        conversationList
                    }
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showNewMsg, onDismiss: { Task { await loadInbox() } }) {
                NewMessageView()
                    .environmentObject(appState)
            }
        }
        .task { await loadInbox(); startPolling() }
        .onDisappear { stopPolling() }
    }

    var errorView: some View {
        VStack(spacing: 12) {
            Spacer()
            Text(error).font(.system(size: 14)).foregroundStyle(Color.evRed)
            Button("Retry") { Task { await loadInbox() } }
                .font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.evPurple)
            Spacer()
        }
    }

    var emptyView: some View {
        VStack(spacing: 16) {
            Spacer()
            Text("💬").font(.system(size: 52))
            Text(conversations.isEmpty ? "No messages yet" : "No results")
                .font(.system(size: 20, weight: .black)).foregroundStyle(.white)
            Text(conversations.isEmpty
                 ? "Start a conversation by tapping + New"
                 : "No conversations match your search")
                .font(.system(size: 13)).foregroundStyle(Color.evSubtext)
                .multilineTextAlignment(.center)
            if conversations.isEmpty {
                Button { showNewMsg = true } label: {
                    Text("Start a Conversation")
                        .font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Color.evPurple).cornerRadius(12)
                }
                .padding(.horizontal, 40)
            }
            Spacer()
        }
        .padding(.horizontal, 40)
    }

    var conversationList: some View {
        List(filtered) { conv in
            NavigationLink(destination: ThreadView(userId: conv.other_user_id, username: conv.other_username)
                            .environmentObject(appState)
                            .environmentObject(CollectionStore.shared)) {
                ConversationRowView(conv: conv)
            }
            .listRowBackground(Color.evBg)
            .listRowSeparatorTint(Color.evCard)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .refreshable { await loadInbox() }
    }

    // ── Data ──────────────────────────────────────────────────────────────────

    @MainActor
    func loadInbox() async {
        do {
            conversations = try await MessagesService.shared.fetchInbox()
            error = ""
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }

    func startPolling() {
        pollTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { _ in
            Task { await loadInbox() }
        }
    }

    func stopPolling() { pollTimer?.invalidate(); pollTimer = nil }
}

// ── Conversation row ──────────────────────────────────────────────────────────

struct ConversationRowView: View {
    let conv: Conversation
    var body: some View {
        HStack(spacing: 12) {
            // Avatar
            ZStack {
                Circle().fill(Color.evPurple.opacity(0.2))
                    .frame(width: 46, height: 46)
                    .overlay(Circle().stroke(Color.evPurple.opacity(0.4), lineWidth: 1.5))
                Text(String(conv.other_username.prefix(1)).uppercased())
                    .font(.system(size: 18, weight: .black))
                    .foregroundStyle(Color.evPurple)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(conv.other_username)
                        .font(.system(size: 14, weight: conv.unread_count > 0 ? .black : .semibold))
                        .foregroundStyle(.white)
                    Spacer()
                    Text(MessagesService.formatMessageTime(conv.last_message_at))
                        .font(.system(size: 11)).foregroundStyle(Color.evMuted)
                }
                HStack {
                    Text((conv.has_card_ref ? "🃏 " : "") + conv.last_message_preview)
                        .font(.system(size: 12,
                                      weight: conv.unread_count > 0 ? .semibold : .regular))
                        .foregroundStyle(conv.unread_count > 0 ? Color(UIColor.lightGray) : Color.evSubtext)
                        .lineLimit(1)
                    Spacer()
                    if conv.unread_count > 0 {
                        ZStack {
                            Circle().fill(Color.evPurple).frame(width: 20, height: 20)
                            Text("\(conv.unread_count)")
                                .font(.system(size: 10, weight: .black))
                                .foregroundStyle(.white)
                        }
                    }
                }
            }
        }
        .padding(.vertical, 8)
    }
}
