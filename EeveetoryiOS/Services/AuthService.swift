// Services/AuthService.swift
// Eeveetory — Auth Service (JWT + Keychain)

import Foundation
import Security

class AuthService {
    static let shared = AuthService()
    private init() {}

    private let tokenKey = "eeveetory_jwt"
    private let userKey  = "eeveetory_user"

    // ── Keychain helpers ──────────────────────────────────────────────────────

    func saveToken(_ token: String) {
        save(key: tokenKey, value: token)
    }

    func getToken() -> String? {
        load(key: tokenKey)
    }

    func clearToken() {
        delete(key: tokenKey)
        delete(key: "eeveetory_last_user_id")
    }

    func saveUser(_ user: EUser) {
        if let data = try? JSONEncoder().encode(user),
           let str  = String(data: data, encoding: .utf8) {
            save(key: userKey, value: str)
        }
    }

    func getSavedUser() -> EUser? {
        guard let str  = load(key: userKey),
              let data = str.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(EUser.self, from: data)
    }

    func clearUser() {
        delete(key: userKey)
    }

    // ── Token validation ──────────────────────────────────────────────────────

    func isTokenExpired(_ token: String) -> Bool {
        let parts = token.split(separator: ".")
        guard parts.count == 3 else { return true }
        var b64 = String(parts[1])
        let rem = b64.count % 4
        if rem > 0 { b64 += String(repeating: "=", count: 4 - rem) }
        guard let data    = Data(base64Encoded: b64),
              let payload = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let exp     = payload["exp"] as? TimeInterval else { return true }
        return Date(timeIntervalSince1970: exp) < Date()
    }

    var isAuthenticated: Bool {
        guard let token = getToken() else { return false }
        return !isTokenExpired(token)
    }

    // ── API calls ─────────────────────────────────────────────────────────────

    func register(username: String, email: String, password: String) async throws -> AuthResponse {
        var req = URLRequest(url: URL(string: API.register)!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(["username": username, "email": email, "password": password])
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
            let err = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            throw AppError((err?["error"] as? String) ?? "Registration failed")
        }
        return try JSONDecoder().decode(AuthResponse.self, from: data)
    }

    func login(login: String, password: String) async throws -> AuthResponse {
        var req = URLRequest(url: URL(string: API.login)!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(["login": login, "password": password])
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
            let err = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            throw AppError((err?["error"] as? String) ?? "Login failed")
        }
        return try JSONDecoder().decode(AuthResponse.self, from: data)
    }

    func logout() async {
        guard let token = getToken() else { return }
        var req = URLRequest(url: URL(string: API.logout)!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        _ = try? await URLSession.shared.data(for: req)
        clearToken()
        clearUser()
    }

    func checkUsernameAvailable(_ username: String) async throws -> Bool {
        let url = URL(string: "\(API.checkUsername)?username=\(username.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")")!
        let (data, _) = try await URLSession.shared.data(from: url)
        let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        return (obj?["available"] as? Bool) == true
    }

    func forgotPassword(email: String) async throws {
        var req = URLRequest(url: URL(string: API.forgotPassword)!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(["email": email])
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
            let err = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            throw AppError((err?["error"] as? String) ?? "Request failed")
        }
    }

    func changePassword(current: String, new: String) async throws {
        guard let token = getToken() else { throw AppError("Not authenticated") }
        var req = URLRequest(url: URL(string: API.changePassword)!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.httpBody = try JSONEncoder().encode(["current_password": current, "new_password": new])
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
            let err = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            throw AppError((err?["error"] as? String) ?? "Password change failed")
        }
    }

    func updateVisibility(_ visibility: String) async throws {
        guard let token = getToken() else { throw AppError("Not authenticated") }
        var req = URLRequest(url: URL(string: API.updateVisibility)!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.httpBody = try JSONEncoder().encode(["catalog_visibility": visibility])
        let (_, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
            throw AppError("Update failed")
        }
    }

    func deleteAccount(password: String) async throws {
        guard let token = getToken() else { throw AppError("Not authenticated") }
        var req = URLRequest(url: URL(string: API.deleteAccount)!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.httpBody = try JSONEncoder().encode(["password": password])
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
            let err = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            throw AppError((err?["error"] as? String) ?? "Delete failed")
        }
    }

    func searchUsers(query: String) async throws -> [SearchedUser] {
        guard let token = getToken() else { throw AppError("Not authenticated") }
        let url = URL(string: "\(API.searchUsers)?q=\(query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")")!
        var req = URLRequest(url: url)
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let (data, _) = try await URLSession.shared.data(for: req)
        let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        let usersArr = obj?["users"] as? [[String: Any]] ?? []
        return usersArr.compactMap { dict -> SearchedUser? in
            guard let id = dict["id"] as? Int,
                  let username = dict["username"] as? String else { return nil }
            return SearchedUser(id: id, username: username,
                                catalog_visibility: dict["catalog_visibility"] as? String)
        }
    }

    // ── Keychain internals ────────────────────────────────────────────────────

    private func save(key: String, value: String) {
        let data = value.data(using: .utf8)!
        let query: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrAccount as String: key,
        ]
        SecItemDelete(query as CFDictionary)
        let attrs: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String:   data,
        ]
        SecItemAdd(attrs as CFDictionary, nil)
    }

    private func load(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String:  true,
            kSecMatchLimit as String:  kSecMatchLimitOne,
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private func delete(key: String) {
        let query: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrAccount as String: key,
        ]
        SecItemDelete(query as CFDictionary)
    }
}

// ── Simple error type ─────────────────────────────────────────────────────────

struct AppError: LocalizedError {
    let msg: String
    init(_ msg: String) { self.msg = msg }
    var errorDescription: String? { msg }
}
