import Foundation

/// Festivos de Colombia (Ley 51 de 1983).
nonisolated enum ColombianHolidays {
    static func holidays(_ year: Int, calendar: Calendar) -> [Date] {
        let dateOf = { (month: Int, day: Int) in calendar.date(from: DateComponents(year: year, month: month, day: day))! }
        let addingDays = { (base: Date, count: Int) in calendar.date(byAdding: .day, value: count, to: base)! }
        // Ley Emiliani: se pasan al lunes siguiente si no caen en lunes (weekday 2).
        let nextMonday = { (date: Date) in addingDays(date, (9 - calendar.component(.weekday, from: date)) % 7) }
        let easter = easterSunday(year, calendar: calendar)

        let fixedDates = [(1, 1), (5, 1), (7, 20), (8, 7), (12, 8), (12, 25)].map { dateOf($0.0, $0.1) }
        // Virgen de Chiquinquirá (9 jul) existe desde la Ley 2578 de 2026.
        let movedToMonday = ([(1, 6), (3, 19), (6, 29), (8, 15), (10, 12), (11, 1), (11, 11)] + (year >= 2026 ? [(7, 9)] : []))
            .map { nextMonday(dateOf($0.0, $0.1)) }
        // Jueves y Viernes Santo; Ascensión, Corpus Christi y Sagrado Corazón ya trasladados al lunes.
        let easterBased = [-3, -2, 43, 64, 71].map { addingDays(easter, $0) }
        return (fixedDates + movedToMonday + easterBased).sorted()
    }

    static func isHoliday(_ date: Date, calendar: Calendar) -> Bool {
        holidays(calendar.component(.year, from: date), calendar: calendar).contains(calendar.startOfDay(for: date))
    }

    /// Algoritmo gregoriano anónimo (Meeus/Jones/Butcher).
    static func easterSunday(_ year: Int, calendar: Calendar) -> Date {
        let a = year % 19, b = year / 100, c = year % 100, d = b / 4, e = b % 4
        let f = (b + 8) / 25, g = (b - f + 1) / 3, h = (19 * a + b - d - g + 15) % 30
        let i = c / 4, k = c % 4, l = (32 + 2 * e + 2 * i - h - k) % 7
        let m = (a + 11 * h + 22 * l) / 451
        let month = (h + l - 7 * m + 114) / 31, day = (h + l - 7 * m + 114) % 31 + 1
        return calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }
}

/// Mes financiero: periodo que empieza el último `startDay` ≤ fecha (Perfil.dc.html).
nonisolated enum FinancialPeriod {
    struct Period: Equatable {
        var start: Date
        /// Último día incluido (inicio del siguiente − 1 día).
        var end: Date

        func contains(_ date: Date, calendar: Calendar) -> Bool {
            date >= start && date < calendar.date(byAdding: .day, value: 1, to: end)!
        }
    }

    static func period(of date: Date, startDay: Int, usePreviousBusinessDay: Bool, calendar: Calendar) -> Period {
        let day = calendar.startOfDay(for: date)
        let month = calendar.date(from: calendar.dateComponents([.year, .month], from: day))!
        // El día hábil anterior puede adelantar el inicio al mes previo, así que se revisa también el mes siguiente.
        let starts = (-1...2).map { start(month: calendar.date(byAdding: .month, value: $0, to: month)!, startDay, usePreviousBusinessDay, calendar) }
        let index = starts.lastIndex { $0 <= day }!
        return Period(start: starts[index], end: calendar.date(byAdding: .day, value: -1, to: starts[index + 1])!)
    }

    /// Los `count` periodos más recientes, empezando por el que contiene `through`.
    static func periods(through latest: Date, count: Int, startDay: Int, usePreviousBusinessDay: Bool, calendar: Calendar) -> [Period] {
        var result: [Period] = []
        var date = latest
        for _ in 0..<count {
            let current = period(of: date, startDay: startDay, usePreviousBusinessDay: usePreviousBusinessDay, calendar: calendar)
            result.append(current)
            date = calendar.date(byAdding: .day, value: -1, to: current.start)!
        }
        return result
    }

    /// −/+ del día de inicio, de 1 a 28 con vuelta (PER-01).
    static func shiftDay(_ day: Int, _ delta: Int) -> Int {
        (day - 1 + delta + 28) % 28 + 1
    }

    /// "Tu próximo periodo empieza en N días (20 dic)" (PER-05).
    static func nextPeriodText(of period: Period, today: Date, locale: Locale, calendar: Calendar) -> String {
        let nextStart = calendar.date(byAdding: .day, value: 1, to: period.end)!
        let daysLeft = calendar.dateComponents([.day], from: calendar.startOfDay(for: today), to: nextStart).day ?? 0
        let dateText = DateText.shortDate(nextStart, locale: locale, calendar: calendar)
        return daysLeft == 1 ? String(.nextPeriodInOneDay(dateText), locale: locale)
                      : String(.nextPeriodInNDays(daysLeft, dateText), locale: locale)
    }

    private static func start(month: Date, _ startDay: Int, _ usePreviousBusinessDay: Bool, _ calendar: Calendar) -> Date {
        var candidate = calendar.date(byAdding: .day, value: startDay - 1, to: month)!
        while usePreviousBusinessDay && (calendar.isDateInWeekend(candidate) || ColombianHolidays.isHoliday(candidate, calendar: calendar)) {
            candidate = calendar.date(byAdding: .day, value: -1, to: candidate)!
        }
        return candidate
    }
}
