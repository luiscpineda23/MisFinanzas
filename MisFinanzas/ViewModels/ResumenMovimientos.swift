import Foundation

enum Filtro: Hashable, CaseIterable {
    case todos, gastos, ingresos

    var titulo: String {
        switch self {
        case .todos: "Todos"
        case .gastos: "Gastos"
        case .ingresos: "Ingresos"
        }
    }
}

/// Qué muestra la pantalla Movimientos: un mes financiero (por su inicio) o un año (MOV-06).
enum VistaMovimientos: Hashable {
    case periodo(Date)
    case ano(Int)
}

/// Totales y agrupaciones de Movimientos.dc.html.
enum ResumenMovimientos {
    struct Ano {
        var periodos: [(periodo: PeriodoFinanciero.Periodo, gastos: Decimal)]
        var ingresos: Decimal
        var gastos: Decimal
        var categorias: [(categoria: String, total: Decimal)]
        var ahorro: Decimal { ingresos - gastos }
    }

    /// Movimientos del periodo según filtro y búsqueda (sin tildes ni mayúsculas), más recientes primero.
    static func filtrar(_ ms: [Movimiento], en p: PeriodoFinanciero.Periodo, filtro: Filtro, busqueda: String,
                        calendar cal: Calendar = .current) -> [Movimiento] {
        let q = busqueda.trimmingCharacters(in: .whitespaces)
        return ms.filter { m in
            p.contiene(m.fecha, calendar: cal)
                && (filtro == .todos || m.esIngreso == (filtro == .ingresos))
                && (q.isEmpty || m.nota.localizedStandardContains(q) || m.categoria.localizedStandardContains(q))
        }
        .sorted { $0.fecha > $1.fecha }
    }

    /// Agrupa por día, en el orden recibido (MOV-04).
    static func agrupar(_ ms: [Movimiento], hoy: Date = .now, calendar cal: Calendar = .current) -> [(titulo: String, items: [Movimiento])] {
        var grupos: [(titulo: String, items: [Movimiento])] = []
        for m in ms {
            let t = Fechas.tituloDia(m.fecha, hoy: hoy, calendar: cal)
            if grupos.last?.titulo == t { grupos[grupos.count - 1].items.append(m) } else { grupos.append((t, [m])) }
        }
        return grupos
    }

    static func totales(_ ms: [Movimiento]) -> (ingresos: Decimal, gastos: Decimal) {
        ms.reduce((Decimal(0), Decimal(0))) { $1.esIngreso ? ($0.0 + $1.monto, $0.1) : ($0.0, $0.1 + $1.monto) }
    }

    /// Gastos por categoría, de mayor a menor (MOV-08).
    static func gastosPorCategoria(_ ms: [Movimiento]) -> [(categoria: String, total: Decimal)] {
        Dictionary(grouping: ms.filter { !$0.esIngreso }, by: \.categoria)
            .map { ($0.key, $0.value.reduce(Decimal(0)) { $0 + $1.monto }) }
            .sorted { $0.1 > $1.1 }
    }

    /// Los 12 periodos financieros que empiezan en `ano` (MOV-07).
    static func ano(_ ms: [Movimiento], ano: Int, diaInicio: Int, habilAnterior: Bool, calendar cal: Calendar = .current) -> Ano {
        // El 28 de diciembre siempre cae en el periodo que empieza en diciembre (diaInicio ≤ 28).
        let dic = cal.date(from: DateComponents(year: ano, month: 12, day: 28))!
        let periodos = PeriodoFinanciero.periodos(hasta: dic, cantidad: 12, diaInicio: diaInicio, habilAnterior: habilAnterior, calendar: cal).reversed()
        let delAno = ms.filter { m in periodos.contains { $0.contiene(m.fecha, calendar: cal) } }
        let t = totales(delAno)
        return Ano(
            periodos: periodos.map { p in (p, totales(delAno.filter { p.contiene($0.fecha, calendar: cal) }).gastos) },
            ingresos: t.ingresos, gastos: t.gastos, categorias: gastosPorCategoria(delAno))
    }

    /// Los últimos 5 periodos con su gasto, para el selector (MOV-06).
    static func opcionesPeriodo(_ ms: [Movimiento], diaInicio: Int, habilAnterior: Bool, hoy: Date = .now,
                                calendar cal: Calendar = .current) -> [(periodo: PeriodoFinanciero.Periodo, gastos: Decimal)] {
        PeriodoFinanciero.periodos(hasta: hoy, cantidad: 5, diaInicio: diaInicio, habilAnterior: habilAnterior, calendar: cal).map { p in
            (p, totales(ms.filter { p.contiene($0.fecha, calendar: cal) }).gastos)
        }
    }

    /// El año actual y los años con movimientos, con su ahorro.
    static func opcionesAno(_ ms: [Movimiento], diaInicio: Int, habilAnterior: Bool, hoy: Date = .now,
                            calendar cal: Calendar = .current) -> [(ano: Int, ahorro: Decimal)] {
        let anos = Set(ms.map { cal.component(.year, from: $0.fecha) } + [cal.component(.year, from: hoy)])
        return anos.sorted(by: >).map { a in
            (a, ano(ms, ano: a, diaInicio: diaInicio, habilAnterior: habilAnterior, calendar: cal).ahorro)
        }
    }
}
