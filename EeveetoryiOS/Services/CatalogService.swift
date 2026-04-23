// Services/CatalogService.swift
// Eeveetory — Public Catalog API Service

import Foundation

class CatalogService {
    static let shared = CatalogService()
    private init() {}

    func fetchUserCatalog(username: String) async throws -> CatalogResponse {
        var req = URLRequest(url: URL(string: API.catalog(username))!)
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token = AuthService.shared.getToken() {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
            let err = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            throw AppError((err?["error"] as? String) ?? "Could not load catalog")
        }
        return try JSONDecoder().decode(CatalogResponse.self, from: data)
    }
}
