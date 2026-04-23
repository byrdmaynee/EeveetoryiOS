// Services/BackupService.swift
// Eeveetory — Backup Encode/Decode + Server Sync (mirrors backup.ts)

import Foundation

class BackupService {
    static let shared = BackupService()
    private init() {}

    // ── Condition / Grader maps ───────────────────────────────────────────────

    private let condToInt: [String: Int] = ["M":5,"NM":4,"LP":3,"MP":2,"HP":1,"DMG":0]
    private let intToCond: [Int: String] = [5:"M",4:"NM",3:"LP",2:"MP",1:"HP",0:"DMG"]
    private let graderToInt: [String: Int] = ["PSA":0,"BGS":1,"CGC":2,"SGC":3,"ACE":4]
    private let intToGrader: [Int: String] = [0:"PSA",1:"BGS",2:"CGC",3:"SGC",4:"ACE"]

    // ── Encode collection → JSON-lines string ─────────────────────────────────

    func encodeCollection(_ cards: [CollectionCard]) -> String {
        cards.compactMap { card -> String? in
            var obj: [String: Any] = [
                "id":   card.card_id,
                "n":    card.card_name,
                "si":   card.set_id,
                "sn":   card.set_name,
                "num":  card.card_number,
                "r":    card.rarity,
                "is":   card.image_small,
                "il":   card.image_large,
                "t":    card.type == .graded ? 1 : 0,
                "qty":  card.quantity,
                "c":    condToInt[card.condition.rawValue] ?? 4,
                "f":    card.foil ? 1 : 0,
                "cost": card.cost_cents,
            ]
            if let gr = card.grader    { obj["gr"]   = graderToInt[gr.rawValue] ?? 0 }
            if let g  = card.grade     { obj["g"]    = Int(g * 10) }
            if let c  = card.cert_number { obj["cert"] = c }
            if let n  = card.notes     { obj["note"] = n }
            if let mp = card.market_price { obj["mp"] = mp }

            guard let data = try? JSONSerialization.data(withJSONObject: obj),
                  let str  = String(data: data, encoding: .utf8)
            else { return nil }
            return str
        }.joined(separator: "\n")
    }

    // ── Decode backup string → CollectionCard array ───────────────────────────

    func decodeBackup(_ backup: String) -> [CollectionCard] {
        let isoFormatter = ISO8601DateFormatter()
        let fallbackDate = ISO8601DateFormatter().string(from: Date())

        return backup
            .split(separator: "\n", omittingEmptySubsequences: true)
            .compactMap { line -> CollectionCard? in
                guard let data = line.data(using: .utf8),
                      let d    = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let id   = d["id"] as? String,
                      let name = d["n"] as? String
                else { return nil }

                let condInt = d["c"] as? Int ?? 4
                let condStr = intToCond[condInt] ?? "NM"
                let condition = CardCondition(rawValue: condStr) ?? .NM

                let typeInt = d["t"] as? Int ?? 0
                let cardType: CardType = typeInt == 1 ? .graded : .raw

                var grader: Grader? = nil
                if let grInt = d["gr"] as? Int, let grStr = intToGrader[grInt] {
                    grader = Grader(rawValue: grStr)
                }

                let grade: Double? = (d["g"] as? Int).map { Double($0) / 10.0 }

                return CollectionCard(
                    id:           UUID().uuidString,
                    card_id:      id,
                    card_name:    name,
                    set_id:       d["si"] as? String ?? "",
                    set_name:     d["sn"] as? String ?? "",
                    card_number:  d["num"] as? String ?? "",
                    rarity:       d["r"] as? String ?? "",
                    image_small:  d["is"] as? String ?? "",
                    image_large:  d["il"] as? String ?? "",
                    type:         cardType,
                    quantity:     d["qty"] as? Int ?? 1,
                    condition:    condition,
                    foil:         (d["f"] as? Int ?? 0) == 1,
                    cost_cents:   d["cost"] as? Int ?? 0,
                    grader:       grader,
                    grade:        grade,
                    cert_number:  d["cert"] as? String,
                    grade_label:  nil,
                    notes:        d["note"] as? String,
                    market_price: d["mp"] as? Double,
                    date_added:   fallbackDate
                )
            }
    }

    // ── Push backup to server ─────────────────────────────────────────────────

    func pushBackup(_ cards: [CollectionCard]) async throws {
        guard let token = AuthService.shared.getToken() else { return }
        let backup = encodeCollection(cards)
        var req = URLRequest(url: URL(string: API.backupPush)!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.httpBody = try JSONEncoder().encode(["backup": backup])
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
            let err = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            throw AppError((err?["error"] as? String) ?? "Backup push failed")
        }
    }

    // ── Pull backup from server ───────────────────────────────────────────────

    func pullBackup() async throws -> [CollectionCard] {
        guard let token = AuthService.shared.getToken() else { return [] }
        var req = URLRequest(url: URL(string: API.backupPull)!)
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
            throw AppError("Backup pull failed")
        }
        let obj    = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        let backup = obj?["backup"] as? String ?? ""
        return decodeBackup(backup)
    }
}
