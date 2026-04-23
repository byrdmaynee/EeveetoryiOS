// Services/MessagesService.swift
// Eeveetory — Messages API Service

import Foundation

class MessagesService {
    static let shared = MessagesService()
    private init() {}

    private func authHeaders() throws -> [String: String] {
        guard let token = AuthService.shared.getToken() else { throw AppError("Not authenticated") }
        return [
            "Content-Type":  "application/json",
            "Authorization": "Bearer \(token)",
        ]
    }

    func fetchInbox() async throws -> [Conversation] {
        var req = URLRequest(url: URL(string: API.messages)!)
        for (k, v) in try authHeaders() { req.setValue(v, forHTTPHeaderField: k) }
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
            let err = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            throw AppError((err?["error"] as? String) ?? "Failed to load inbox")
        }
        return try JSONDecoder().decode(InboxResponse.self, from: data).conversations
    }

    func fetchThread(userId: Int) async throws -> ThreadResponse {
        var req = URLRequest(url: URL(string: API.thread(userId))!)
        for (k, v) in try authHeaders() { req.setValue(v, forHTTPHeaderField: k) }
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
            let err = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            throw AppError((err?["error"] as? String) ?? "Failed to load thread")
        }
        return try JSONDecoder().decode(ThreadResponse.self, from: data)
    }

    func sendMessage(receiverUsername: String, text: String, cardRef: CardRef? = nil) async throws {
        var req = URLRequest(url: URL(string: API.sendMessage)!)
        req.httpMethod = "POST"
        for (k, v) in try authHeaders() { req.setValue(v, forHTTPHeaderField: k) }
        var body: [String: Any] = ["receiver_username": receiverUsername, "text": text]
        if let cr = cardRef {
            body["card_ref"] = [
                "card_id":   cr.card_id,
                "card_name": cr.card_name,
                "set_name":  cr.set_name,
                "image_url": cr.image_url,
                "number":    cr.number,
            ]
        }
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, resp) = try await URLSession.shared.data(for: req)
        let statusCode = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard statusCode >= 200 && statusCode < 300 else {
            let err = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            throw AppError((err?["error"] as? String) ?? "Failed to send message")
        }
    }

    func markRead(userId: Int) async throws {
        var req = URLRequest(url: URL(string: API.markRead(userId))!)
        req.httpMethod = "POST"
        for (k, v) in try authHeaders() { req.setValue(v, forHTTPHeaderField: k) }
        _ = try await URLSession.shared.data(for: req)
    }

    // ── Time formatting ───────────────────────────────────────────────────────

    static func formatTime(_ dateStr: String) -> String {
        guard let date = parseDate(dateStr) else { return dateStr }
        let diff = Date().timeIntervalSince(date)
        let mins = Int(diff / 60)
        let hrs  = Int(diff / 3600)
        let days = Int(diff / 86400)
        if mins < 1  { return "now" }
        if mins < 60 { return "\(mins)m" }
        if hrs < 24  { return "\(hrs)h" }
        if days < 7  { return "\(days)d" }
        let f = DateFormatter(); f.dateStyle = .short
        return f.string(from: date)
    }

    static func formatMessageTime(_ dateStr: String) -> String {
        guard let date = parseDate(dateStr) else { return dateStr }
        let diff = Date().timeIntervalSince(date)
        let mins = Int(diff / 60)
        let hrs  = Int(diff / 3600)
        let days = Int(diff / 86400)
        if mins < 1  { return "just now" }
        if mins < 60 { return "\(mins)m ago" }
        if hrs < 24  { return "\(hrs)h ago" }
        if days < 7  { return "\(days)d ago" }
        let f = DateFormatter(); f.dateStyle = .short
        return f.string(from: date)
    }

    private static func parseDate(_ str: String) -> Date? {
        let fmts = ["yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd'T'HH:mm:ssZ", "yyyy-MM-dd'T'HH:mm:ss.SSSZ"]
        for fmt in fmts {
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.dateFormat = fmt
            if let d = f.date(from: str) { return d }
        }
        return ISO8601DateFormatter().date(from: str)
    }
}
