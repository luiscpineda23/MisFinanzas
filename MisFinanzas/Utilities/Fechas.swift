import Foundation

/// Textos de fecha como en los diseños: "20 nov", "20 nov – 19 dic", "26 de noviembre".
nonisolated enum Fechas {
    static let meses = ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"]
    static let mesesLargos = ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto",
                              "septiembre", "octubre", "noviembre", "diciembre"]

    static func corta(_ f: Date, calendar cal: Calendar = .current) -> String {
        "\(cal.component(.day, from: f)) \(meses[cal.component(.month, from: f) - 1])"
    }

    /// "20 nov – 19 dic", con el año del fin si `conAno`.
    static func rango(_ p: PeriodoFinanciero.Periodo, conAno: Bool = false, calendar cal: Calendar = .current) -> String {
        "\(corta(p.inicio, calendar: cal)) – \(corta(p.fin, calendar: cal))" + (conAno ? " \(cal.component(.year, from: p.fin))" : "")
    }

    /// Título de grupo en la lista de movimientos: "Hoy", "Ayer" o "26 de noviembre".
    static func tituloDia(_ f: Date, hoy: Date, calendar cal: Calendar = .current) -> String {
        let dias = cal.dateComponents([.day], from: cal.startOfDay(for: f), to: cal.startOfDay(for: hoy)).day
        switch dias {
        case 0: return "Hoy"
        case 1: return "Ayer"
        default: return "\(cal.component(.day, from: f)) de \(mesesLargos[cal.component(.month, from: f) - 1])"
        }
    }
}
