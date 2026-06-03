import Foundation

struct ExchangeRateResponse: Decodable {
    let timeLastUpdateUtc: String?
    let rates: [String: Double]

    private enum CodingKeys: String, CodingKey {
        case timeLastUpdateUtc = "time_last_update_utc"
        case rates
    }
}

protocol ExchangeRateServing {
    func fetchLatestRates(base: String) async throws -> ExchangeRateResponse
}

struct ExchangeRateService: ExchangeRateServing {
    func fetchLatestRates(base: String) async throws -> ExchangeRateResponse {
        let url = URL(string: "https://open.er-api.com/v6/latest/\(base)")!
        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse, 200..<300 ~= httpResponse.statusCode else {
            throw URLError(.badServerResponse)
        }

        return try JSONDecoder().decode(ExchangeRateResponse.self, from: data)
    }
}
