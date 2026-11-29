import Foundation

/// Festivos de Colombia (Ley 51 de 1983).
nonisolated enum FestivosColombia {
    static func festivos(_ ano: Int, calendar cal: Calendar) -> [Date] {
        let fecha = { (m: Int, d: Int) in cal.date(from: DateComponents(year: ano, month: m, day: d))! }
        let dias = { (base: Date, n: Int) in cal.date(byAdding: .day, value: n, to: base)! }
        // Ley Emiliani: se pasan al lunes siguiente si no caen en lunes (weekday 2).
        let lunes = { (f: Date) in dias(f, (9 - cal.component(.weekday, from: f)) % 7) }
        let pascua = domingoDePascua(ano, calendar: cal)

        let fijos = [(1, 1), (5, 1), (7, 20), (8, 7), (12, 8), (12, 25)].map { fecha($0.0, $0.1) }
        // Virgen de Chiquinquirá (9 jul) existe desde la Ley 2578 de 2026.
        let trasladables = ([(1, 6), (3, 19), (6, 29), (8, 15), (10, 12), (11, 1), (11, 11)] + (ano >= 2026 ? [(7, 9)] : []))
            .map { lunes(fecha($0.0, $0.1)) }
        // Jueves y Viernes Santo; Ascensión, Corpus Christi y Sagrado Corazón ya trasladados al lunes.
        let movibles = [-3, -2, 43, 64, 71].map { dias(pascua, $0) }
        return (fijos + trasladables + movibles).sorted()
    }

    static func esFestivo(_ f: Date, calendar cal: Calendar) -> Bool {
        festivos(cal.component(.year, from: f), calendar: cal).contains(cal.startOfDay(for: f))
    }

    /// Algoritmo gregoriano anónimo (Meeus/Jones/Butcher).
    static func domingoDePascua(_ y: Int, calendar cal: Calendar) -> Date {
        let a = y % 19, b = y / 100, c = y % 100, d = b / 4, e = b % 4
        let f = (b + 8) / 25, g = (b - f + 1) / 3, h = (19 * a + b - d - g + 15) % 30
        let i = c / 4, k = c % 4, l = (32 + 2 * e + 2 * i - h - k) % 7
        let m = (a + 11 * h + 22 * l) / 451
        let mes = (h + l - 7 * m + 114) / 31, dia = (h + l - 7 * m + 114) % 31 + 1
        return cal.date(from: DateComponents(year: y, month: mes, day: dia))!
    }
}

/// Mes financiero: periodo que empieza el último `diaInicio` ≤ fecha (Perfil.dc.html).
nonisolated enum PeriodoFinanciero {
    struct Periodo: Equatable {
        var inicio: Date
        /// Último día incluido (inicio del siguiente − 1 día).
        var fin: Date

        func contiene(_ f: Date, calendar cal: Calendar) -> Bool {
            f >= inicio && f < cal.date(byAdding: .day, value: 1, to: fin)!
        }
    }

    static func periodo(de fecha: Date, diaInicio: Int, habilAnterior: Bool, calendar cal: Calendar) -> Periodo {
        let dia = cal.startOfDay(for: fecha)
        let mes = cal.date(from: cal.dateComponents([.year, .month], from: dia))!
        // El día hábil anterior puede adelantar el inicio al mes previo, así que se revisa también el mes siguiente.
        let inicios = (-1...2).map { inicio(mes: cal.date(byAdding: .month, value: $0, to: mes)!, diaInicio, habilAnterior, cal) }
        let k = inicios.lastIndex { $0 <= dia }!
        return Periodo(inicio: inicios[k], fin: cal.date(byAdding: .day, value: -1, to: inicios[k + 1])!)
    }

    /// Los `cantidad` periodos más recientes, empezando por el que contiene `hasta`.
    static func periodos(hasta: Date, cantidad: Int, diaInicio: Int, habilAnterior: Bool, calendar cal: Calendar) -> [Periodo] {
        var resultado: [Periodo] = []
        var fecha = hasta
        for _ in 0..<cantidad {
            let p = periodo(de: fecha, diaInicio: diaInicio, habilAnterior: habilAnterior, calendar: cal)
            resultado.append(p)
            fecha = cal.date(byAdding: .day, value: -1, to: p.inicio)!
        }
        return resultado
    }

    /// −/+ del día de inicio, de 1 a 28 con vuelta (PER-01).
    static func moverDia(_ dia: Int, _ delta: Int) -> Int {
        (dia - 1 + delta + 28) % 28 + 1
    }

    /// "Tu próximo periodo empieza en N días (20 dic)" (PER-05).
    static func textoProximo(de p: Periodo, hoy: Date, calendar cal: Calendar) -> String {
        let siguiente = cal.date(byAdding: .day, value: 1, to: p.fin)!
        let n = cal.dateComponents([.day], from: cal.startOfDay(for: hoy), to: siguiente).day ?? 0
        return "Tu próximo periodo empieza en \(n) \(n == 1 ? "día" : "días") (\(Fechas.corta(siguiente, calendar: cal)))"
    }

    private static func inicio(mes: Date, _ diaInicio: Int, _ habilAnterior: Bool, _ cal: Calendar) -> Date {
        var f = cal.date(byAdding: .day, value: diaInicio - 1, to: mes)!
        while habilAnterior && (cal.isDateInWeekend(f) || FestivosColombia.esFestivo(f, calendar: cal)) {
            f = cal.date(byAdding: .day, value: -1, to: f)!
        }
        return f
    }
}
