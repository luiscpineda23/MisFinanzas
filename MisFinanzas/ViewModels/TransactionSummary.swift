import Foundation

enum TransactionFilter: Hashable, CaseIterable {
    case all, expenses, income

    var title: LocalizedStringResource {
        switch self {
        case .all: .all
        case .expenses: .expenses
        case .income: .incomes
        }
    }
}

/// Qué muestra la pantalla Movimientos: un mes financiero (por su inicio) o un año (MOV-06).
enum PeriodSelection: Hashable {
    case period(Date)
    case year(Int)
}

/// Totales y agrupaciones de Movimientos.dc.html.
enum TransactionSummary {
    struct YearSummary {
        var periods: [(period: FinancialPeriod.Period, expenses: Decimal)]
        var income: Decimal
        var expenses: Decimal
        var categories: [(category: String, total: Decimal)]
        var savings: Decimal { income - expenses }
    }

    /// Movimientos del periodo según filtro y búsqueda (sin tildes ni mayúsculas), más recientes primero.
    static func filtered(_ transactions: [Transaction], in period: FinancialPeriod.Period, filter: TransactionFilter, searchText: String,
                         locale: Locale, calendar: Calendar = .current) -> [Transaction] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        return transactions.filter { transaction in
            period.contains(transaction.date, calendar: calendar)
                && (filter == .all || transaction.isIncome == (filter == .income))
                && (query.isEmpty || transaction.note.localizedStandardContains(query) || transaction.category.translated(locale).localizedStandardContains(query))
        }
        .sorted { $0.date > $1.date }
    }

    /// Agrupa por día, en el orden recibido (MOV-04).
    static func groupedByDay(_ transactions: [Transaction], today: Date = .now, locale: Locale,
                             calendar: Calendar = .current) -> [(title: String, items: [Transaction])] {
        var groups: [(title: String, items: [Transaction])] = []
        for transaction in transactions {
            let title = DateText.dayTitle(transaction.date, today: today, locale: locale, calendar: calendar)
            if groups.last?.title == title { groups[groups.count - 1].items.append(transaction) } else { groups.append((title, [transaction])) }
        }
        return groups
    }

    static func totals(_ transactions: [Transaction]) -> (income: Decimal, expenses: Decimal) {
        transactions.reduce((Decimal(0), Decimal(0))) { $1.isIncome ? ($0.0 + $1.amount, $0.1) : ($0.0, $0.1 + $1.amount) }
    }

    /// Gastos por categoría, de mayor a menor (MOV-08).
    static func expensesByCategory(_ transactions: [Transaction]) -> [(category: String, total: Decimal)] {
        Dictionary(grouping: transactions.filter { !$0.isIncome }, by: \.category)
            .map { ($0.key, $0.value.reduce(Decimal(0)) { $0 + $1.amount }) }
            .sorted { $0.1 > $1.1 }
    }

    /// Los 12 periodos financieros que empiezan en `year` (MOV-07).
    static func yearSummary(_ transactions: [Transaction], year: Int, startDay: Int, usePreviousBusinessDay: Bool, calendar: Calendar = .current) -> YearSummary {
        // El 28 de diciembre siempre cae en el periodo que empieza en diciembre (diaInicio ≤ 28).
        let lateDecember = calendar.date(from: DateComponents(year: year, month: 12, day: 28))!
        let periods = FinancialPeriod.periods(through: lateDecember, count: 12, startDay: startDay, usePreviousBusinessDay: usePreviousBusinessDay, calendar: calendar).reversed()
        let inYear = transactions.filter { transaction in periods.contains { $0.contains(transaction.date, calendar: calendar) } }
        let yearTotals = totals(inYear)
        return YearSummary(
            periods: periods.map { period in (period, totals(inYear.filter { period.contains($0.date, calendar: calendar) }).expenses) },
            income: yearTotals.income, expenses: yearTotals.expenses, categories: expensesByCategory(inYear))
    }

    /// Los últimos 5 periodos con su gasto, para el selector (MOV-06).
    static func periodOptions(_ transactions: [Transaction], startDay: Int, usePreviousBusinessDay: Bool, today: Date = .now,
                              calendar: Calendar = .current) -> [(period: FinancialPeriod.Period, expenses: Decimal)] {
        FinancialPeriod.periods(through: today, count: 5, startDay: startDay, usePreviousBusinessDay: usePreviousBusinessDay, calendar: calendar).map { period in
            (period, totals(transactions.filter { period.contains($0.date, calendar: calendar) }).expenses)
        }
    }

    /// El año actual y los años con movimientos, con su ahorro.
    static func yearOptions(_ transactions: [Transaction], startDay: Int, usePreviousBusinessDay: Bool, today: Date = .now,
                            calendar: Calendar = .current) -> [(year: Int, savings: Decimal)] {
        let years = Set(transactions.map { calendar.component(.year, from: $0.date) } + [calendar.component(.year, from: today)])
        return years.sorted(by: >).map { year in
            (year, yearSummary(transactions, year: year, startDay: startDay, usePreviousBusinessDay: usePreviousBusinessDay, calendar: calendar).savings)
        }
    }
}
