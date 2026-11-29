import Foundation

/// Textos y fechas de GastosFijos.dc.html y NuevoFijo.dc.html.
nonisolated enum ResumenFijos {
    static let diasSemana = ["Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado", "Domingo"]

    /// "Día 5", "Días 5 y 20", "Lunes" o "5 mar" (FIJ-04).
    static func etiquetaDia(_ f: Frecuencia, dias: [Int]) -> String {
        switch f {
        case .mensual: "Día \(dias[0])"
        case .quincenal: "Días \(dias[0]) y \(dias[1])"
        case .semanal: diasSemana[dias[0] - 1]
        case .anual: "\(dias[0]) \(Fechas.meses[dias[1] - 1])"
        }
    }

    /// "Hoy", "En 1 día", "En N días" (FIJ-10).
    static func cuando(_ fecha: Date, hoy: Date, calendar cal: Calendar = .current) -> String {
        let n = cal.dateComponents([.day], from: cal.startOfDay(for: hoy), to: cal.startOfDay(for: fecha)).day ?? 0
        return n == 0 ? "Hoy" : n == 1 ? "En 1 día" : "En \(n) días"
    }

    /// Próximos `cantidad` pagos cuyo aviso (a las 9:00, `diasAntes` días antes) aún no ha pasado (FIJ-09).
    /// `omitir`: pagos que no necesitan aviso, como los ya marcados en el periodo actual.
    static func avisos(_ f: Frecuencia, dias: [Int], diasAntes: Int, desde ahora: Date, cantidad: Int = 2,
                       omitir: (Date) -> Bool = { _ in false }, calendar cal: Calendar = .current) -> [(aviso: Date, pago: Date)] {
        var r: [(aviso: Date, pago: Date)] = []
        var desde = ahora
        // El tope evita un bucle infinito si `omitir` descarta todo.
        for _ in 0..<(cantidad + 60) where r.count < cantidad {
            let pago = f.proxima(dias: dias, desde: desde, calendar: cal)
            desde = cal.date(byAdding: .day, value: 1, to: pago)!
            let dia = cal.date(byAdding: .day, value: -diasAntes, to: pago)!
            let aviso = cal.date(bySettingHour: 9, minute: 0, second: 0, of: dia)!
            if aviso > ahora && !omitir(pago) { r.append((aviso, pago)) }
        }
        return r
    }
}
