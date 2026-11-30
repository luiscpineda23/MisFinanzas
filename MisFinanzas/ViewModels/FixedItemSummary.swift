import Foundation

/// Textos y fechas de GastosFijos.dc.html y NuevoFijo.dc.html.
nonisolated enum FixedItemSummary {
    /// 1 = lunes … 7 = domingo: "Lunes" / "Monday".
    static func weekdayName(_ weekday: Int, locale: Locale) -> String {
        // weekdaySymbols empieza en domingo.
        DateText.localizedCalendar(locale).weekdaySymbols[weekday % 7].capitalized(with: locale)
    }

    /// "Día 5", "Días 5 y 20", "Lunes" o "5 mar" (FIJ-04).
    static func dayLabel(_ frequency: Frequency, days: [Int], locale: Locale) -> String {
        switch frequency {
        case .monthly: String(.dayN(days[0]), locale: locale)
        case .biweekly: String(.daysNAndN(days[0], days[1]), locale: locale)
        case .weekly: weekdayName(days[0], locale: locale)
        case .yearly: DateText.dayMonth(days[0], days[1], locale: locale)
        }
    }

    /// "Hoy", "En 1 día", "En N días" (FIJ-10).
    static func relativeDay(_ date: Date, today: Date, locale: Locale, calendar: Calendar = .current) -> String {
        let daysAway = calendar.dateComponents([.day], from: calendar.startOfDay(for: today), to: calendar.startOfDay(for: date)).day ?? 0
        return daysAway == 0 ? String(.today, locale: locale) : daysAway == 1 ? String(.inOneDay, locale: locale) : String(.inNDays(daysAway), locale: locale)
    }

    /// Próximos `count` pagos cuyo aviso (a las 9:00, `daysBefore` días antes) aún no ha pasado (FIJ-09).
    /// `skip`: pagos que no necesitan aviso, como los ya marcados en el periodo actual.
    static func reminderDates(_ frequency: Frequency, days: [Int], daysBefore: Int, from now: Date, count: Int = 2,
                              skip: (Date) -> Bool = { _ in false }, calendar: Calendar = .current) -> [(notifyAt: Date, payment: Date)] {
        var dates: [(notifyAt: Date, payment: Date)] = []
        var searchStart = now
        // El tope evita un bucle infinito si `skip` descarta todo.
        for _ in 0..<(count + 60) where dates.count < count {
            let payment = frequency.nextDate(days: days, from: searchStart, calendar: calendar)
            searchStart = calendar.date(byAdding: .day, value: 1, to: payment)!
            let day = calendar.date(byAdding: .day, value: -daysBefore, to: payment)!
            let notifyAt = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: day)!
            if notifyAt > now && !skip(payment) { dates.append((notifyAt, payment)) }
        }
        return dates
    }
}
