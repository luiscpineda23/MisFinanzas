import Foundation

/// Tasas de open.er-api.com con caché en disco (MON-03, MON-04). Solo se envía el código de la moneda base.
nonisolated enum TasasDeCambio {
    /// Monedas que se pueden elegir como base o en un movimiento.
    static let monedas = ["COP", "USD", "EUR", "MXN", "GBP"]
    static let cacheURL = URL.cachesDirectory.appending(path: "tasas.json")
    /// Atribución que pide el proveedor gratuito.
    static let proveedor = URL(string: "https://www.exchangerate-api.com")!

    struct Tasas: Codable, Equatable {
        var base: String
        /// Fecha de la tasa según el proveedor.
        var fecha: Date
        /// Cuándo se consultó; el proveedor actualiza una vez al día.
        var consultada: Date
        /// Unidades de cada moneda por 1 de la base.
        var valores: [String: Double]

        /// Cuánto vale 1 de `moneda` en la base.
        func tasa(_ moneda: String) -> Decimal? {
            guard let v = valores[moneda], v > 0 else { return nil }
            return Decimal(1 / v).redondeado(6)
        }
    }

    private struct Respuesta: Decodable {
        let result: String
        let base_code: String
        let time_last_update_unix: TimeInterval
        let rates: [String: Double]
    }

    /// Devuelve la caché si tiene menos de 12 horas; si no, consulta. Sin conexión, la caché que haya (o nil).
    static func obtener(base: String, sesion: URLSession = .shared, cache: URL = cacheURL, ahora: Date = .now) async -> Tasas? {
        let guardadas = (try? Data(contentsOf: cache)).flatMap { try? JSONDecoder().decode(Tasas.self, from: $0) }
        let enCache = guardadas?.base == base ? guardadas : nil
        if let t = enCache, ahora.timeIntervalSince(t.consultada) < 12 * 3600 { return t }
        do {
            let (data, _) = try await sesion.data(from: URL(string: "https://open.er-api.com/v6/latest/\(base)")!)
            let r = try JSONDecoder().decode(Respuesta.self, from: data)
            guard r.result == "success" else { return enCache }
            let t = Tasas(base: r.base_code, fecha: Date(timeIntervalSince1970: r.time_last_update_unix), consultada: ahora, valores: r.rates)
            try? JSONEncoder().encode(t).write(to: cache, options: .atomic)
            return t
        } catch {
            return enCache
        }
    }

    /// Monto en la moneda base, a centavos (MON-02).
    static func convertir(_ monto: Decimal, tasa: Decimal) -> Decimal {
        (monto * tasa).redondeado(2)
    }
}
