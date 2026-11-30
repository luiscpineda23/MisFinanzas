import Foundation

/// Textos y series de Deudas.dc.html, DetalleDeuda.dc.html y BolaDeNieve.dc.html.
nonisolated enum DebtSummary {
    /// Saldo al final de cada mes pagando la cuota fija; [0] es hoy. Vacío si la cuota no cubre el interés.
    static func balances(balance: Double, installment: Double, monthlyRate: Double) -> [Double] {
        guard let months = Interest.remainingMonths(balance: balance, installment: installment, monthlyRate: monthlyRate) else { return [] }
        var series = [balance]
        for _ in 0..<min(months, PayoffPlan.monthLimit) { series.append(Interest.balanceAfterPayment(balance: series.last!, installment: installment, monthlyRate: monthlyRate)) }
        return series
    }

    /// Las 6 barras de "Saldo proyectado": hoy, 4 puntos cada ⌈n/5⌉ meses y el mes final (DEU-10).
    static func chartPoints(balance: Double, installment: Double, monthlyRate: Double) -> [(month: Int, balance: Double)] {
        let series = balances(balance: balance, installment: installment, monthlyRate: monthlyRate)
        guard series.count > 1 else { return [] }
        let lastMonth = series.count - 1
        let step = max(1, Int((Double(lastMonth) / 5).rounded(.up)))
        let months = Array(Set(stride(from: 0, to: lastMonth, by: step).prefix(5) + [lastMonth])).sorted()
        return months.map { ($0, series[$0]) }
    }

    /// "feb 2029" o, corto, "feb 29": el mes `k` meses después de `from`.
    static func monthLabel(_ offset: Int, from start: Date, abbreviated: Bool = false, locale: Locale, calendar: Calendar = .current) -> String {
        let date = calendar.date(byAdding: .month, value: offset, to: start)!
        let year = calendar.component(.year, from: date)
        return "\(DateText.shortMonthName(calendar.component(.month, from: date), locale: locale)) \(abbreviated ? String(format: "%02d", year % 100) : String(year))"
    }

    /// Fracción → "28,5%" (o "28.5%" en inglés). Todo porcentaje visible pasa por aquí: el signo y su
    /// posición dependen del idioma, así que no se escriben en Localizable.xcstrings.
    static func percentText(_ fraction: Double, decimals: Int = 1, locale: Locale) -> String {
        fraction.formatted(.percent.precision(.fractionLength(0...decimals)).locale(locale))
    }

    /// Para buscar tipos sin tildes ni mayúsculas (DEU-07).
    static func normalized(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).trimmingCharacters(in: .whitespaces)
    }
}
