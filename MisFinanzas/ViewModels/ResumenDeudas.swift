import Foundation

/// Textos y series de Deudas.dc.html, DetalleDeuda.dc.html y BolaDeNieve.dc.html.
nonisolated enum ResumenDeudas {
    /// Saldo al final de cada mes pagando la cuota fija; [0] es hoy. Vacío si la cuota no cubre el interés.
    static func saldos(saldo: Double, cuota: Double, tasaMensual r: Double) -> [Double] {
        guard let n = Interes.mesesRestantes(saldo: saldo, cuota: cuota, tasaMensual: r) else { return [] }
        var s = [saldo]
        for _ in 0..<min(n, PlanDePago.tope) { s.append(Interes.saldoTrasPago(saldo: s.last!, cuota: cuota, tasaMensual: r)) }
        return s
    }

    /// Las 6 barras de "Saldo proyectado": hoy, 4 puntos cada ⌈n/5⌉ meses y el mes final (DEU-10).
    static func puntos(saldo: Double, cuota: Double, tasaMensual r: Double) -> [(mes: Int, saldo: Double)] {
        let s = saldos(saldo: saldo, cuota: cuota, tasaMensual: r)
        guard s.count > 1 else { return [] }
        let n = s.count - 1
        let paso = max(1, Int((Double(n) / 5).rounded(.up)))
        let meses = Array(Set(stride(from: 0, to: n, by: paso).prefix(5) + [n])).sorted()
        return meses.map { ($0, s[$0]) }
    }

    /// "feb 2029" o, corto, "feb 29": el mes `k` meses después de `desde`.
    static func mes(_ k: Int, desde: Date, corto: Bool = false, calendar cal: Calendar = .current) -> String {
        let f = cal.date(byAdding: .month, value: k, to: desde)!
        let ano = cal.component(.year, from: f)
        return "\(Fechas.meses[cal.component(.month, from: f) - 1]) \(corto ? String(format: "%02d", ano % 100) : String(ano))"
    }

    /// Fracción → "28,5%" con el separador de es_CO.
    static func porcentaje(_ fraccion: Double, decimales: Int = 1) -> String {
        (fraccion * 100).formatted(.number.precision(.fractionLength(0...decimales)).locale(Locale(identifier: "es_CO"))) + "%"
    }

    /// Para buscar tipos sin tildes ni mayúsculas (DEU-07).
    static func normalizar(_ s: String) -> String {
        s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).trimmingCharacters(in: .whitespaces)
    }
}
