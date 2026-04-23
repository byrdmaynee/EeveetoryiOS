// ViewModels/AppState.swift
// Eeveetory — Global App State / Auth Store

import Foundation
import SwiftUI

@MainActor
class AppState: ObservableObject {
    static let shared = AppState()
    private init() {}

    @Published var currentUser: EUser? = nil
    @Published var isAuthenticated: Bool = false

    func restoreSession() {
        if AuthService.shared.isAuthenticated,
           let user = AuthService.shared.getSavedUser() {
            currentUser     = user
            isAuthenticated = true
        }
    }

    func login(token: String, user: EUser) {
        AuthService.shared.saveToken(token)
        AuthService.shared.saveUser(user)
        currentUser     = user
        isAuthenticated = true
    }

    func logout() {
        Task {
            await AuthService.shared.logout()
            CollectionStore.shared.clearAll()
            currentUser     = nil
            isAuthenticated = false
        }
    }

    func updateUser(_ user: EUser) {
        currentUser = user
        AuthService.shared.saveUser(user)
    }
}
