// Services/API.swift
// Eeveetory — API Configuration

import Foundation

enum API {
    static let base = "https://byrdmayne.com/api"

    // Auth
    static let register         = "\(base)/auth/register"
    static let login            = "\(base)/auth/login"
    static let logout           = "\(base)/auth/logout"
    static let forgotPassword   = "\(base)/auth/forgot-password"
    static let resetPassword    = "\(base)/auth/reset-password"
    static let changePassword   = "\(base)/auth/change-password"
    static let updateVisibility = "\(base)/auth/update-visibility"
    static let deleteAccount    = "\(base)/auth/delete-account"

    // User
    static let me              = "\(base)/user/me"
    static let checkUsername   = "\(base)/user/check"
    static let searchUsers     = "\(base)/users/search"

    // Backup
    static let backupPush = "\(base)/backup/push"
    static let backupPull = "\(base)/backup/pull"

    // Messages
    static let messages    = "\(base)/messages"
    static let sendMessage = "\(base)/messages/send"

    static func catalog(_ username: String) -> String { "\(base)/catalog/@\(username)" }
    static func thread(_ userId: Int) -> String        { "\(base)/messages/\(userId)" }
    static func markRead(_ userId: Int) -> String      { "\(base)/messages/\(userId)/read" }

    // PokéTCG
    static let pokeTCGBase = "https://api.pokemontcg.io/v2"
    static let pokeTCGKey  = "" // Optional: add your key for higher limits
}
