import Foundation

/// Frecuencias de NuevoFijo.dc.html.
nonisolated enum Frequency: String, Codable, CaseIterable {
    case monthly, biweekly, weekly, yearly

    var paymentsPerYear: Int {
        switch self {
        case .monthly: 12
        case .biweekly: 24
        case .weekly: 52
        case .yearly: 1
        }
    }

    func yearlyAmount(_ amount: Double) -> Double { amount * Double(paymentsPerYear) }
    func monthlyAmount(_ amount: Double) -> Double { yearlyAmount(amount) / 12 }

    /// Fracción de `total` (0 si no hay total).
    static func share(_ part: Double, of total: Double) -> Double {
        total > 0 ? part / total : 0
    }

    /// Próxima fecha ≥ `from` (hoy cuenta).
    /// `days`: mensual [día del mes] · quincenal [día1, día2] · semanal [1 = lunes … 7 = domingo] · anual [día, mes].
    /// Un día que el mes no tiene (31 en noviembre) cae en el último día del mes.
    func nextDate(days: [Int], from start: Date, calendar: Calendar) -> Date {
        let today = calendar.startOfDay(for: start)
        switch self {
        case .monthly, .biweekly:
            let month = calendar.date(from: calendar.dateComponents([.year, .month], from: today))!
            return (0...1).flatMap { monthOffset in
                days.map { Self.dayInMonth(calendar.date(byAdding: .month, value: monthOffset, to: month)!, day: $0, calendar) }
            }.filter { $0 >= today }.min()!
        case .weekly:
            // Calendar.weekday: 1 = domingo … 7 = sábado.
            let targetWeekday = days[0] % 7 + 1
            let delta = (targetWeekday - calendar.component(.weekday, from: today) + 7) % 7
            return calendar.date(byAdding: .day, value: delta, to: today)!
        case .yearly:
            let year = calendar.component(.year, from: today)
            return (0...1).map { yearOffset in
                Self.dayInMonth(calendar.date(from: DateComponents(year: year + yearOffset, month: days[1]))!, day: days[0], calendar)
            }.first { $0 >= today }!
        }
    }

    private static func dayInMonth(_ month: Date, day: Int, _ calendar: Calendar) -> Date {
        let lastDay = calendar.range(of: .day, in: .month, for: month)!.count
        return calendar.date(byAdding: .day, value: min(day, lastDay) - 1, to: month)!
    }
}
