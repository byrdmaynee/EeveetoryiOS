// Views/Settings/AccountSettingsView.swift
// Eeveetory — Account Settings (password, visibility, delete)

import SwiftUI

struct AccountSettingsView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    // Change password
    @State private var currentPassword = ""
    @State private var newPassword      = ""
    @State private var confirmPassword  = ""
    @State private var changingPassword = false
    @State private var passwordMessage  = ""

    // Visibility
    @State private var catalogVisibility: String = "public"
    @State private var savingVisibility  = false
    @State private var visibilityMessage = ""

    // Delete account
    @State private var showDeleteAlert   = false
    @State private var deletePassword    = ""
    @State private var deletingAccount   = false
    @State private var deleteError       = ""

    var body: some View {
        NavigationStack {
            ZStack {
                Color.evBg.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {

                        // Change password
                        SectionGroup(title: "SECURITY") {
                            VStack(alignment: .leading, spacing: 12) {
                                SectionLabel(text: "Current Password")
                                EVTextField(placeholder: "Current password",
                                            text: $currentPassword, isSecure: true)
                                SectionLabel(text: "New Password")
                                EVTextField(placeholder: "New password (min 6 chars)",
                                            text: $newPassword, isSecure: true)
                                SectionLabel(text: "Confirm New Password")
                                EVTextField(placeholder: "Confirm new password",
                                            text: $confirmPassword, isSecure: true)

                                if !passwordMessage.isEmpty {
                                    Text(passwordMessage)
                                        .font(.system(size: 13))
                                        .foregroundStyle(passwordMessage.contains("✓") ? Color.evGreen : Color.evRed)
                                }

                                EVButton(title: "Change Password", loading: changingPassword) {
                                    Task { await changePassword() }
                                }
                            }
                            .padding(16)
                        }

                        // Catalog visibility
                        SectionGroup(title: "CATALOG VISIBILITY") {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Control who can see your Pokémon card catalog.")
                                    .font(.system(size: 13)).foregroundStyle(Color.evSubtext)

                                HStack(spacing: 10) {
                                    ForEach(["public", "private"], id: \.self) { v in
                                        Button { catalogVisibility = v } label: {
                                            Label(v.capitalized,
                                                  systemImage: v == "public" ? "globe" : "lock")
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundStyle(catalogVisibility == v ? Color.evPurple : Color.evSubtext)
                                                .frame(maxWidth: .infinity).padding(.vertical, 12)
                                                .background(catalogVisibility == v ? Color.evPurple.opacity(0.15) : Color.evCard)
                                                .overlay(RoundedRectangle(cornerRadius: 10)
                                                    .stroke(catalogVisibility == v ? Color.evPurple : Color.evBorder, lineWidth: 1.5))
                                                .cornerRadius(10)
                                        }
                                    }
                                }

                                if !visibilityMessage.isEmpty {
                                    Text(visibilityMessage)
                                        .font(.system(size: 13))
                                        .foregroundStyle(visibilityMessage.contains("✓") ? Color.evGreen : Color.evRed)
                                }

                                EVButton(title: "Save Visibility", loading: savingVisibility) {
                                    Task { await saveVisibility() }
                                }
                            }
                            .padding(16)
                        }

                        // Danger zone
                        SectionGroup(title: "DANGER ZONE") {
                            Button { showDeleteAlert = true } label: {
                                HStack {
                                    Image(systemName: "trash").foregroundStyle(Color.evRed)
                                    Text("Delete My Account")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(Color.evRed)
                                    Spacer()
                                    Image(systemName: "chevron.right").foregroundStyle(Color.evMuted)
                                }
                                .padding(.horizontal, 16).padding(.vertical, 14)
                            }
                        }

                        Spacer(minLength: 60)
                    }
                    .padding(.horizontal, 16).padding(.top, 16)
                }
            }
            .navigationTitle("Account Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }.foregroundStyle(Color.evSubtext)
                }
            }
            .alert("Delete Account", isPresented: $showDeleteAlert) {
                SecureField("Enter your password", text: $deletePassword)
                Button("Delete", role: .destructive) { Task { await deleteAccount() } }
                Button("Cancel", role: .cancel) { deletePassword = "" }
            } message: {
                Text("This permanently deletes your account and all data. This cannot be undone.")
            }
        }
        .onAppear {
            catalogVisibility = appState.currentUser?.catalog_visibility ?? "public"
        }
    }

    @MainActor
    func changePassword() async {
        passwordMessage = ""
        guard !currentPassword.isEmpty else { passwordMessage = "Enter your current password."; return }
        guard newPassword.count >= 6    else { passwordMessage = "New password must be at least 6 chars."; return }
        guard newPassword == confirmPassword else { passwordMessage = "Passwords do not match."; return }
        changingPassword = true
        do {
            try await AuthService.shared.changePassword(current: currentPassword, new: newPassword)
            passwordMessage = "✓ Password changed successfully."
            currentPassword = ""; newPassword = ""; confirmPassword = ""
        } catch {
            passwordMessage = error.localizedDescription
        }
        changingPassword = false
    }

    @MainActor
    func saveVisibility() async {
        visibilityMessage = ""
        savingVisibility  = true
        do {
            try await AuthService.shared.updateVisibility(catalogVisibility)
            visibilityMessage = "✓ Visibility updated."
            if var user = appState.currentUser {
                user = EUser(id: user.id, username: user.username, email: user.email,
                             catalog_visibility: catalogVisibility)
                appState.updateUser(user)
            }
        } catch {
            visibilityMessage = error.localizedDescription
        }
        savingVisibility = false
    }

    @MainActor
    func deleteAccount() async {
        deletingAccount = true
        do {
            try await AuthService.shared.deleteAccount(password: deletePassword)
            appState.logout()
        } catch {
            deleteError = error.localizedDescription
        }
        deletingAccount = false
        deletePassword = ""
    }
}
