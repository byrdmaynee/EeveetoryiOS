// Views/Settings/SettingsView.swift
// Eeveetory — Settings Tab

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var store:    CollectionStore
    @State private var syncing     = false
    @State private var loggingOut  = false
    @State private var showLogoutAlert = false
    @State private var syncMessage: String? = nil
    @State private var showAccountSettings = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.evBg.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        // Title
                        Text("Settings")
                            .font(.system(size: 26, weight: .black))
                            .foregroundStyle(.white)
                            .padding(.top, 8)

                        // Account card
                        SectionGroup(title: "ACCOUNT") {
                            HStack(spacing: 14) {
                                ZStack {
                                    Circle()
                                        .fill(Color.evPurple.opacity(0.15))
                                        .frame(width: 52, height: 52)
                                        .overlay(Circle().stroke(Color.evPurple.opacity(0.3), lineWidth: 2))
                                    Text("🦊").font(.system(size: 26))
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(appState.currentUser?.username ?? "")
                                        .font(.system(size: 17, weight: .black)).foregroundStyle(.white)
                                    Text(appState.currentUser?.email ?? "")
                                        .font(.system(size: 13)).foregroundStyle(Color.evSubtext)
                                }
                            }
                            .padding(16)
                        }

                        // Collection stats
                        SectionGroup(title: "COLLECTION") {
                            HStack {
                                SettingsStat(label: "Unique", value: "\(store.items.count)")
                                SettingsStat(label: "Total",  value: "\(store.totalCards)")
                                SettingsStat(label: "Spent",  value: "$\(String(format:"%.0f", store.totalCost))",
                                             color: .evGreen)
                            }
                            .padding(.vertical, 16).padding(.horizontal, 8)
                        }

                        // Backup & Sync
                        SectionGroup(title: "BACKUP & SYNC") {
                            SettingsRow(emoji: "☁️",
                                        label: "Save to Server",
                                        sub:   "Back up your collection now",
                                        loading: syncing) {
                                Task { await handlePush() }
                            }
                            Divider().background(Color.evBorder).padding(.horizontal, 16)
                            SettingsRow(emoji: "📥",
                                        label: "Restore from Server",
                                        sub:   "Replace local data with server backup",
                                        loading: syncing) {
                                Task { await handlePull() }
                            }
                        }

                        // Options
                        SectionGroup(title: "OPTIONS") {
                            SettingsRow(emoji: "📤",
                                        label: "Export Collection",
                                        sub:   "Download as CSV or Excel") {
                                // Coming soon
                            }
                            Divider().background(Color.evBorder).padding(.horizontal, 16)
                            SettingsRow(emoji: "👤",
                                        label: "Account Settings",
                                        sub:   "Email, password, visibility") {
                                showAccountSettings = true
                            }
                        }

                        if let msg = syncMessage {
                            Text(msg)
                                .font(.system(size: 13))
                                .foregroundStyle(msg.contains("fail") || msg.contains("error")
                                                 ? Color.evRed : Color.evGreen)
                                .padding(.horizontal, 4)
                        }

                        // Logout
                        Button { showLogoutAlert = true } label: {
                            Text("Log Out")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(Color.evRed)
                                .frame(maxWidth: .infinity).padding(.vertical, 16)
                                .background(Color.evRed.opacity(0.1))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.evRed.opacity(0.35), lineWidth: 1.5))
                                .cornerRadius(14)
                        }
                        .opacity(loggingOut ? 0.5 : 1)
                        .disabled(loggingOut)

                        Text("Eeveetory v1.0 · byrdmayne.com")
                            .font(.system(size: 11)).foregroundStyle(Color.evMuted)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.bottom, 60)
                    }
                    .padding(.horizontal, 16)
                }
            }
            .navigationBarHidden(true)
            .alert("Log Out", isPresented: $showLogoutAlert) {
                Button("Log Out", role: .destructive) { handleLogout() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Are you sure you want to log out?")
            }
            .sheet(isPresented: $showAccountSettings) {
                AccountSettingsView()
                    .environmentObject(appState)
            }
        }
    }

    func handleLogout() {
        loggingOut = true
        appState.logout()
    }

    @MainActor
    func handlePush() async {
        syncing = true; syncMessage = nil
        do {
            try await BackupService.shared.pushBackup(store.items)
            syncMessage = "✓ \(store.items.count) cards backed up to server."
        } catch {
            syncMessage = "Backup failed: \(error.localizedDescription)"
        }
        syncing = false
    }

    @MainActor
    func handlePull() async {
        syncing = true; syncMessage = nil
        do {
            let cards = try await BackupService.shared.pullBackup()
            store.items = cards
            store.save()
            syncMessage = "✓ \(cards.count) cards restored from server."
        } catch {
            syncMessage = "Restore failed: \(error.localizedDescription)"
        }
        syncing = false
    }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

struct SectionGroup<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Color.evMuted)
                .tracking(1.2)
                .padding(.leading, 4)
            VStack(spacing: 0) { content() }
                .background(Color.evCard)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.evBorder, lineWidth: 1))
                .cornerRadius(14)
        }
    }
}

struct SettingsStat: View {
    let label: String
    let value: String
    var color: Color = .white
    var body: some View {
        VStack(spacing: 2) {
            Text(value).font(.system(size: 18, weight: .black)).foregroundStyle(color)
            Text(label).font(.system(size: 11)).foregroundStyle(Color.evSubtext)
        }
        .frame(maxWidth: .infinity)
    }
}

struct SettingsRow: View {
    let emoji:   String
    let label:   String
    let sub:     String
    var loading: Bool = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(emoji).font(.system(size: 20))
                VStack(alignment: .leading, spacing: 1) {
                    Text(label).font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
                    Text(sub).font(.system(size: 12)).foregroundStyle(Color.evSubtext)
                }
                Spacer()
                if loading {
                    ProgressView().tint(.evPurple)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.evMuted)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
        .disabled(loading)
    }
}
