// Services/PokeTCGService.swift
// Eeveetory — PokéTCG API v2 Service

import Foundation

class PokeTCGService {
    static let shared = PokeTCGService()
    private init() {}

    func searchCards(query: String, page: Int = 1, pageSize: Int = 20) async throws -> (cards: [PokeTCGCard], total: Int) {
        var comps = URLComponents(string: "\(API.pokeTCGBase)/cards")!
        comps.queryItems = [
            URLQueryItem(name: "q",        value: query),
            URLQueryItem(name: "page",     value: String(page)),
            URLQueryItem(name: "pageSize", value: String(pageSize)),
            URLQueryItem(name: "orderBy",  value: "name"),
        ]
        var req = URLRequest(url: comps.url!)
        if !API.pokeTCGKey.isEmpty {
            req.setValue(API.pokeTCGKey, forHTTPHeaderField: "X-Api-Key")
        }
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
            throw AppError("PokéTCG API error")
        }
        let decoded = try JSONDecoder().decode(PokeTCGResponse.self, from: data)
        return (decoded.data, decoded.totalCount)
    }

    func getCardById(_ id: String) async throws -> PokeTCGCard {
        var req = URLRequest(url: URL(string: "\(API.pokeTCGBase)/cards/\(id)")!)
        if !API.pokeTCGKey.isEmpty {
            req.setValue(API.pokeTCGKey, forHTTPHeaderField: "X-Api-Key")
        }
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
            throw AppError("Card not found")
        }
        struct Wrapper: Codable { let data: PokeTCGCard }
        return try JSONDecoder().decode(Wrapper.self, from: data).data
    }
}
