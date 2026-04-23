// Views/Auth/LoginView.swift
// Eeveetory — Login Screen

import SwiftUI

struct LoginView: View {
    @EnvironmentObject var appState: AppState
    @State var showRegister = false

    @State private var login    = ""
    @State private var password = ""
    @State private var showPass = false
    @State private var loading  = false
    @State private var error    = ""

    @State private var showForgot     = false
    @State private var forgotEmail    = ""
    @State private var forgotSent     = false
    @State private var forgotLoading  = false
    @State private var forgotError    = ""

    var body: some View {
        ZStack {
            Color.evBg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // Header
                    VStack(spacing: 10) {
                        Text("🦊").font(.system(size: 52))
                        Text("Welcome back")
                            .font(.system(size: 28, weight: .black))
                            .foregroundStyle(.white)
                        Text("Log in to your Eeveetory account")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.evSubtext)
                    }
                    .padding(.top, 70)
                    .padding(.bottom, 36)

                    VStack(alignment: .leading, spacing: 4) {
                        ErrorBanner(message: error)

                        SectionLabel(text: "Username or Email")
                        EVTextField(placeholder: "Enter username or email",
                                    text: $login,
                                    keyboardType: .emailAddress)

                        SectionLabel(text: "Password").padding(.top, 14)
                        HStack(spacing: 10) {
                            EVTextField(placeholder: "Enter password",
                                        text: $password,
                                        isSecure: !showPass)
                            Button(showPass ? "Hide" : "Show") { showPass.toggle() }
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.evPurple)
                        }

                        HStack {
                            Spacer()
                            Button("Forgot password?") {
                                forgotEmail = ""; forgotSent = false
                                forgotError = ""; showForgot = true
                            }
                            .font(.system(size: 13))
                            .foregroundStyle(Color.evPurple)
                        }
                        .padding(.top, 6).padding(.bottom, 20)

                        EVButton(title: "Log In", loading: loading) { handleLogin() }
                    }
                    .padding(.horizontal, 28)

                    // Switch to register
                    HStack(spacing: 0) {
                        Text("Don't have an account? ")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.evSubtext)
                        Button("Create one") { showRegister = true }
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Color.evPurple)
                    }
                    .padding(.top, 28)
                    .padding(.bottom, 40)
                }
            }
        }
        .fullScreenCover(isPresented: $showRegister) {
            RegisterView(showLogin: $showRegister)
                .environmentObject(appState)
        }
        .sheet(isPresented: $showForgot) { forgotSheet }
    }

    // ── Forgot password sheet ─────────────────────────────────────────────────

    var forgotSheet: some View {
        ZStack {
            Color.evBg.ignoresSafeArea()
            VStack(spacing: 16) {
                if forgotSent {
                    Text("Email Sent ✓")
                        .font(.system(size: 20, weight: .black)).foregroundStyle(.white)
                    Text("If that email is registered, a reset link has been sent. Check your inbox.")
                        .font(.system(size: 14)).foregroundStyle(Color.evSubtext)
                        .multilineTextAlignment(.center)
                    EVButton(title: "Done") { showForgot = false }
                } else {
                    Text("Reset Password")
                        .font(.system(size: 20, weight: .black)).foregroundStyle(.white)
                    Text("Enter your email and we'll send you a reset link.")
                        .font(.system(size: 14)).foregroundStyle(Color.evSubtext)
                        .multilineTextAlignment(.center)
                    ErrorBanner(message: forgotError)
                    EVTextField(placeholder: "Your email address", text: $forgotEmail,
                                keyboardType: .emailAddress)
                    EVButton(title: "Send Reset Link", loading: forgotLoading) { handleForgot() }
                    EVButton(title: "Cancel", style: .secondary) { showForgot = false }
                }
            }
            .padding(28)
        }
    }

    // ── Actions ───────────────────────────────────────────────────────────────

    func handleLogin() {
        error = ""
        guard !login.trimmingCharacters(in: .whitespaces).isEmpty, !password.isEmpty else {
            error = "Please enter your username/email and password."
            return
        }
        loading = true
        Task {
            do {
                let res = try await AuthService.shared.login(
                    login: login.trimmingCharacters(in: .whitespaces),
                    password: password
                )
                appState.login(token: res.token, user: res.user)
                // Sync collection from server
                if let pulled = try? await BackupService.shared.pullBackup() {
                    CollectionStore.shared.items = pulled
                    CollectionStore.shared.save()
                }
            } catch {
                self.error = error.localizedDescription
            }
            loading = false
        }
    }

    func handleForgot() {
        forgotError = ""
        guard !forgotEmail.trimmingCharacters(in: .whitespaces).isEmpty else {
            forgotError = "Please enter your email address."
            return
        }
        forgotLoading = true
        Task {
            do {
                try await AuthService.shared.forgotPassword(
                    email: forgotEmail.trimmingCharacters(in: .whitespaces)
                )
                forgotSent = true
            } catch {
                forgotError = error.localizedDescription
            }
            forgotLoading = false
        }
    }
}
