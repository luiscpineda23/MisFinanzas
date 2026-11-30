import Foundation

/// Tasas de open.er-api.com con caché en disco (MON-03, MON-04). Solo se envía el código de la moneda base.
nonisolated enum ExchangeRates {
    /// Monedas que se pueden elegir como base o en un movimiento.
    static let currencies = ["COP", "USD", "EUR", "MXN", "GBP"]
    static let cacheURL = URL.cachesDirectory.appending(path: "rates.json")
    /// Atribución que pide el proveedor gratuito.
    static let provider = URL(string: "https://www.exchangerate-api.com")!

    struct Rates: Codable, Equatable {
        var base: String
        /// Fecha de la tasa según el proveedor.
        var date: Date
        /// Cuándo se consultó; el proveedor actualiza una vez al día.
        var fetchedAt: Date
        /// Unidades de cada moneda por 1 de la base.
        var values: [String: Double]

        /// Cuánto vale 1 de `currency` en la base.
        func rate(_ currency: String) -> Decimal? {
            guard let value = values[currency], value > 0 else { return nil }
            return Decimal(1 / value).roundedTo(6)
        }
    }

    private struct APIResponse: Decodable {
        let result: String
        let base_code: String
        let time_last_update_unix: TimeInterval
        let rates: [String: Double]
    }

    /// Devuelve la caché si tiene menos de 12 horas; si no, consulta. Sin conexión, la caché que haya (o nil).
    static func load(base: String, session: URLSession = .shared, cache: URL = cacheURL, now: Date = .now) async -> Rates? {
        let saved = (try? Data(contentsOf: cache)).flatMap { try? JSONDecoder().decode(Rates.self, from: $0) }
        let cached = saved?.base == base ? saved : nil
        if let cached = cached, now.timeIntervalSince(cached.fetchedAt) < 12 * 3600 { return cached }
        do {
            let (data, _) = try await session.data(from: URL(string: "https://open.er-api.com/v6/latest/\(base)")!)
            let response = try JSONDecoder().decode(APIResponse.self, from: data)
            guard response.result == "success" else { return cached }
            let fresh = Rates(base: response.base_code, date: Date(timeIntervalSince1970: response.time_last_update_unix), fetchedAt: now, values: response.rates)
            try? JSONEncoder().encode(fresh).write(to: cache, options: .atomic)
            return fresh
        } catch {
            return cached
        }
    }

    /// Monto en la moneda base, a centavos (MON-02).
    static func convert(_ amount: Decimal, rate: Decimal) -> Decimal {
        (amount * rate).roundedTo(2)
    }
}
