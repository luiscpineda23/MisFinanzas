import Foundation

/// Frecuencias de NuevoFijo.dc.html.
nonisolated enum Frecuencia: String, Codable, CaseIterable {
    case mensual, quincenal, semanal, anual

    var pagosPorAno: Int {
        switch self {
        case .mensual: 12
        case .quincenal: 24
        case .semanal: 52
        case .anual: 1
        }
    }

    func anual(_ monto: Double) -> Double { monto * Double(pagosPorAno) }
    func mensualizado(_ monto: Double) -> Double { anual(monto) / 12 }

    /// Fracción de `total` (0 si no hay total).
    static func porcentaje(_ parte: Double, de total: Double) -> Double {
        total > 0 ? parte / total : 0
    }

    /// Próxima fecha ≥ `desde` (hoy cuenta).
    /// `dias`: mensual [día del mes] · quincenal [día1, día2] · semanal [1 = lunes … 7 = domingo] · anual [día, mes].
    /// Un día que el mes no tiene (31 en noviembre) cae en el último día del mes.
    func proxima(dias: [Int], desde: Date, calendar cal: Calendar) -> Date {
        let hoy = cal.startOfDay(for: desde)
        switch self {
        case .mensual, .quincenal:
            let mes = cal.date(from: cal.dateComponents([.year, .month], from: hoy))!
            return (0...1).flatMap { k in
                dias.map { Self.enMes(cal.date(byAdding: .month, value: k, to: mes)!, dia: $0, cal) }
            }.filter { $0 >= hoy }.min()!
        case .semanal:
            // Calendar.weekday: 1 = domingo … 7 = sábado.
            let objetivo = dias[0] % 7 + 1
            let delta = (objetivo - cal.component(.weekday, from: hoy) + 7) % 7
            return cal.date(byAdding: .day, value: delta, to: hoy)!
        case .anual:
            let ano = cal.component(.year, from: hoy)
            return (0...1).map { k in
                Self.enMes(cal.date(from: DateComponents(year: ano + k, month: dias[1]))!, dia: dias[0], cal)
            }.first { $0 >= hoy }!
        }
    }

    private static func enMes(_ mes: Date, dia: Int, _ cal: Calendar) -> Date {
        let ultimo = cal.range(of: .day, in: .month, for: mes)!.count
        return cal.date(byAdding: .day, value: min(dia, ultimo) - 1, to: mes)!
    }
}
