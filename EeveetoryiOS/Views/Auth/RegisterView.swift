// Views/Auth/RegisterView.swift
// Eeveetory — Register Screen

import SwiftUI

struct RegisterView: View {
    @EnvironmentObject var appState: AppState
    @Binding var showLogin: Bool   // dismiss back to login

    @State private var username        = ""
    @State private var email           = ""
    @State private var password        = ""
    @State private var confirmPassword = ""
    @State private var showPass        = false
    @State private var loading         = false
    @State private var error           = ""
    @State private var usernameAvail: Bool? = nil
    @State private var checkingUsername = false

    var body: some View {
        ZStack {
            Color.evBg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // Header
                    VStack(spacing: 10) {
                        Text("🦊").font(.system(size: 52))
                        Text("Create Account")
                            .font(.system(size: 28, weight: .black))
                            .foregroundStyle(.white)
                        Text("Start cataloging your collection")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.evSubtext)
                    }
                    .padding(.top, 70)
                    .padding(.bottom, 36)

                    VStack(alignment: .leading, spacing: 4) {
                        ErrorBanner(message: error)

                        SectionLabel(text: "Username")
                        HStack(spacing: 8) {
                            EVTextField(placeholder: "Choose a username", text: $username)
                                .onChange(of: username) { _, _ in checkUsername() }
                            if checkingUsername {
                                ProgressView().tint(.evPurple).frame(width: 20)
                            } else if let avail = usernameAvail {
                                Text(avail ? "✓" : "✗")
                                    .foregroundStyle(avail ? Color.evGreen : Color.evRed)
                                    .font(.system(size: 18, weight: .bold))
                            }
                        }

                        SectionLabel(text: "Email").padding(.top, 14)
                        EVTextField(placeholder: "Enter email address", text: $email,
                                    keyboardType: .emailAddress)

                        SectionLabel(text: "Password").padding(.top, 14)
                        HStack(spacing: 10) {
                            EVTextField(placeholder: "Create a password",
                                        text: $password, isSecure: !showPass)
                            Button(showPass ? "Hide" : "Show") { showPass.toggle() }
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.evPurple)
                        }

                        SectionLabel(text: "Confirm Password").padding(.top, 14)
                        EVTextField(placeholder: "Confirm your password",
                                    text: $confirmPassword, isSecure: !showPass)

                        EVButton(title: "Create Account", loading: loading) { handleRegister() }
                            .padding(.top, 24)
                    }
                    .padding(.horizontal, 28)

                    // Switch to login
                    HStack(spacing: 0) {
                        Text("Already have an account? ")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.evSubtext)
                        Button("Log in") { showLogin = false }
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Color.evPurple)
                    }
                    .padding(.top, 28)
                    .padding(.bottom, 40)
                }
            }
        }
    }

    // ── Username availability debounce ────────────────────────────────────────

    @State private var usernameCheckTask: Task<Void, Never>? = nil

    func checkUsername() {
        usernameCheckTask?.cancel()
        let u = username.trimmingCharacters(in: .whitespaces)
        guard u.count >= 3 else { usernameAvail = nil; return }
        checkingUsername = true
        usernameCheckTask = Task {
            try? await Task.sleep(nanoseconds: 500_000_000) // 0.5s debounce
            guard !Task.isCancelled else { return }
            do {
                let avail = try await AuthService.shared.checkUsernameAvailable(u)
                await MainActor.run { usernameAvail = avail; checkingUsername = false }
            } catch {
                await MainActor.run { checkingUsername = false }
            }
        }
    }

    // ── Register ──────────────────────────────────────────────────────────────

    func handleRegister() {
        error = ""
        let u = username.trimmingCharacters(in: .whitespaces)
        let e = email.trimmingCharacters(in: .whitespaces)
        guard u.count >= 3 else { error = "Username must be at least 3 characters."; return }
        guard e.contains("@") else { error = "Please enter a valid email address."; return }
        guard password.count >= 6 else { error = "Password must be at least 6 characters."; return }
        guard password == confirmPassword else { error = "Passwords do not match."; return }
        loading = true
        Task {
            do {
                let res = try await AuthService.shared.register(username: u, email: e, password: password)
                appState.login(token: res.token, user: res.user)
            } catch {
                self.error = error.localizedDescription
            }
            loading = false
        }
    }
}
