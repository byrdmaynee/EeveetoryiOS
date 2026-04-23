// Models/Models.swift
// Eeveetory — Shared Data Models

import Foundation

// ── Auth ──────────────────────────────────────────────────────────────────────

struct EUser: Codable, Equatable {
    let id: Int
    let username: String
    let email: String
    var catalog_visibility: String? // "public" | "private"
}

struct AuthResponse: Codable {
    let token: String
    let user: EUser
}

// ── Collection ────────────────────────────────────────────────────────────────

enum CardCondition: String, Codable, CaseIterable {
    case M, NM, LP, MP, HP, DMG

    var label: String {
        switch self {
        case .M:   return "Mint"
        case .NM:  return "Near Mint"
        case .LP:  return "Lightly Played"
        case .MP:  return "Moderately Played"
        case .HP:  return "Heavily Played"
        case .DMG: return "Damaged"
        }
    }

    var color: String {
        switch self {
        case .M:   return "#ffd166"
        case .NM:  return "#06d6a0"
        case .LP:  return "#4cc9f0"
        case .MP:  return "#f8961e"
        case .HP:  return "#f3722c"
        case .DMG: return "#e63946"
        }
    }
}

enum CardType: String, Codable, CaseIterable {
    case raw, graded
}

enum Grader: String, Codable, CaseIterable {
    case PSA, BGS, CGC, SGC, ACE

    var color: String {
        switch self {
        case .PSA: return "#e63946"
        case .BGS: return "#4cc9f0"
        case .CGC: return "#06d6a0"
        case .SGC: return "#ffd166"
        case .ACE: return "#9b5de5"
        }
    }
}

struct CollectionCard: Identifiable, Codable, Equatable {
    var id: String
    var card_id: String
    var card_name: String
    var set_id: String
    var set_name: String
    var card_number: String
    var rarity: String
    var image_small: String
    var image_large: String
    var type: CardType
    var quantity: Int
    var condition: CardCondition
    var foil: Bool
    var cost_cents: Int
    var grader: Grader?
    var grade: Double?
    var cert_number: String?
    var grade_label: String?
    var notes: String?
    var market_price: Double?
    var date_added: String
    var date_updated: String?

    static func gradeLabel(grader: Grader, grade: Double) -> String {
        if grade == 10 { return (grader == .BGS || grader == .CGC || grader == .SGC || grader == .ACE) ? "Pristine" : "Gem Mint" }
        if grade >= 9.5 { return "Gem Mint+" }
        if grade >= 9   { return "Mint" }
        if grade >= 8   { return "Near Mint-Mint" }
        if grade >= 7   { return "Near Mint" }
        return "Good"
    }
}

// ── PokéTCG ───────────────────────────────────────────────────────────────────

struct PokeTCGCard: Codable, Identifiable {
    let id: String
    let name: String
    let number: String
    let rarity: String?
    let set: PokeTCGSet
    let images: PokeTCGImages?
    let tcgplayer: TCGPlayer?
}

struct PokeTCGSet: Codable {
    let id: String
    let name: String
    let releaseDate: String?
}

struct PokeTCGImages: Codable {
    let small: String?
    let large: String?
}

struct TCGPlayer: Codable {
    let prices: TCGPrices?
}

struct TCGPrices: Codable {
    let normal: PriceEntry?
    let holofoil: PriceEntry?
    let reverseHolofoil: PriceEntry?
}

struct PriceEntry: Codable {
    let market: Double?
}

struct PokeTCGResponse: Codable {
    let data: [PokeTCGCard]
    let totalCount: Int
    let page: Int
}

extension PokeTCGCard {
    func marketPrice(foil: Bool = false) -> Double? {
        let prices = tcgplayer?.prices
        if foil, let holo = prices?.holofoil?.market { return holo }
        if let normal = prices?.normal?.market { return normal }
        if let holo = prices?.holofoil?.market { return holo }
        return nil
    }
}

// ── Messages ─────────────────────────────────────────────────────────────────

struct CardRef: Codable, Equatable {
    let card_id: String
    let card_name: String
    let set_name: String
    let image_url: String
    let number: String
}

struct Message: Codable, Identifiable {
    let id: Int
    let sender_id: Int
    let receiver_id: Int
    let sender_username: String
    let text: String
    let card_ref: CardRef?
    let read_at: String?
    let created_at: String
}

struct Conversation: Codable, Identifiable {
    var id: Int { other_user_id }
    let other_user_id: Int
    let other_username: String
    let last_message_at: String
    let last_message_preview: String
    let has_card_ref: Bool
    let unread_count: Int
}

struct InboxResponse: Codable {
    let conversations: [Conversation]
}

struct ThreadResponse: Codable {
    struct OtherUser: Codable {
        let id: Int
        let username: String
    }
    let other_user: OtherUser
    let messages: [Message]
}

// ── Catalog ───────────────────────────────────────────────────────────────────

struct CatalogCard: Codable, Identifiable {
    var id: String { pokeTCG_query }
    let set_id: String
    let card_num: String
    let type: String
    let condition: String?
    let foil: Bool?
    let quantity: Int
    let cost: String?
    let cost_cents: Int?
    let grader: String?
    let grade: Double?
    let grade_label: String?
    let pokeTCG_query: String
    var card_name: String?
    var set_name: String?
    var image_small: String?
    var image_large: String?
    var market_price: Double?
}

struct CatalogStats: Codable {
    let unique_cards: Int
    let total_cards: Int
    let total_sets: Int
    let total_cost: String?
}

struct CatalogResponse: Codable {
    let username: String
    let catalog_visibility: String
    let show_cost: Bool
    let updated_at: String?
    let cards: [CatalogCard]
    let stats: CatalogStats
}

// ── User Search ───────────────────────────────────────────────────────────────

struct SearchedUser: Codable, Identifiable {
    let id: Int
    let username: String
    let catalog_visibility: String?
}
