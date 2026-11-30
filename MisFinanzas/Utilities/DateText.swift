import Foundation

/// Textos de fecha como en los diseños: "20 nov", "20 nov – 19 dic", "26 de noviembre"; en inglés "Nov 20", "November 26".
nonisolated enum DateText {
    /// Las del diseño ("sep", no el "sept" de ICU en español).
    static let spanishShortMonths = ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"]
    static let spanishMonthNames = ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto",
                                    "septiembre", "octubre", "noviembre", "diciembre"]

    /// Calendario solo para los nombres de meses y días en `locale`.
    static func localizedCalendar(_ locale: Locale) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        return calendar
    }

    /// Mes abreviado (1 a 12): "nov" / "Nov".
    static func shortMonthName(_ month: Int, locale: Locale) -> String {
        locale.isEnglish ? localizedCalendar(locale).shortMonthSymbols[month - 1] : spanishShortMonths[month - 1]
    }

    /// "20 nov" / "Nov 20".
    static func dayMonth(_ day: Int, _ month: Int, locale: Locale) -> String {
        let monthName = Self.shortMonthName(month, locale: locale)
        return locale.isEnglish ? "\(monthName) \(day)" : "\(day) \(monthName)"
    }

    static func shortDate(_ date: Date, locale: Locale, calendar: Calendar) -> String {
        dayMonth(calendar.component(.day, from: date), calendar.component(.month, from: date), locale: locale)
    }

    /// "20 nov – 19 dic", con el año del fin si `withYear`.
    static func periodRange(_ period: FinancialPeriod.Period, withYear: Bool = false, locale: Locale, calendar: Calendar) -> String {
        let yearSuffix = withYear ? "\(locale.isEnglish ? "," : "") \(calendar.component(.year, from: period.end))" : ""
        return "\(shortDate(period.start, locale: locale, calendar: calendar)) – \(shortDate(period.end, locale: locale, calendar: calendar))" + yearSuffix
    }

    /// Título de grupo en la lista de movimientos: "Hoy", "Ayer" o "26 de noviembre".
    static func dayTitle(_ date: Date, today: Date, locale: Locale, calendar: Calendar) -> String {
        let daysAgo = calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: today)).day
        let day = calendar.component(.day, from: date), month = calendar.component(.month, from: date)
        switch daysAgo {
        case 0: return String(.today, locale: locale)
        case 1: return String(.yesterday, locale: locale)
        default: return locale.isEnglish ? "\(localizedCalendar(locale).monthSymbols[month - 1]) \(day)" : "\(day) de \(spanishMonthNames[month - 1])"
        }
    }
}
