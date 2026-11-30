import XCTest
@testable import MisFinanzas

@MainActor
final class TransactionsTests: XCTestCase {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Bogota")!
        return calendar
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    // Los datos de ejemplo de Movimientos.dc.html, con hoy = 29 nov 2026.
    private lazy var sampleTransactions = [
        Transaction(amount: 186_500, isIncome: false, category: "Comida", date: date(2026, 11, 29), note: "Mercado"),
        Transaction(amount: 520_000, isIncome: true, category: "Freelance", date: date(2026, 11, 28, 18), note: "Proyecto Workana"),
        Transaction(amount: 120_000, isIncome: false, category: "Transporte", date: date(2026, 11, 28, 9), note: "Gasolina"),
        Transaction(amount: 6_280_000, isIncome: true, category: "Salario", date: date(2026, 11, 26)),
        Transaction(amount: 84_000, isIncome: false, category: "Comida", date: date(2026, 11, 26), note: "Restaurante"),
        Transaction(amount: 99_000, isIncome: false, category: "Ocio", date: date(2026, 11, 19)), // periodo anterior
    ]
    private var period: FinancialPeriod.Period {
        FinancialPeriod.period(of: date(2026, 11, 29), startDay: 20, usePreviousBusinessDay: false, calendar: calendar)
    }

    func testKeypad() {
        XCTAssertEqual(Keypad.press("0", "5"), "5")
        XCTAssertEqual(Keypad.press("", "000"), "")
        XCTAssertEqual(Keypad.press("12", "000"), "12000")
        XCTAssertEqual(Keypad.press("1234567890", "1"), "1234567890")
        XCTAssertEqual(Keypad.press("123456789", "000"), "123456789")
        XCTAssertEqual(Keypad.press("120", "⌫"), "12")
        XCTAssertEqual(Keypad.press("", "⌫"), "")
    }

    func testDates() {
        XCTAssertEqual(DateText.periodRange(period, locale: es, calendar: calendar), "20 nov – 19 dic")
        XCTAssertEqual(DateText.periodRange(period, withYear: true, locale: es, calendar: calendar), "20 nov – 19 dic 2026")
        let today = date(2026, 11, 29)
        XCTAssertEqual(DateText.dayTitle(date(2026, 11, 29, 8), today: today, locale: es, calendar: calendar), "Hoy")
        XCTAssertEqual(DateText.dayTitle(date(2026, 11, 28), today: today, locale: es, calendar: calendar), "Ayer")
        XCTAssertEqual(DateText.dayTitle(date(2026, 11, 26), today: today, locale: es, calendar: calendar), "26 de noviembre")
        // AJU-08: en inglés cambia el orden y los nombres; septiembre sigue siendo "sep" en español.
        XCTAssertEqual(DateText.periodRange(period, withYear: true, locale: en, calendar: calendar), "Nov 20 – Dec 19, 2026")
        XCTAssertEqual(DateText.dayTitle(date(2026, 11, 28), today: today, locale: en, calendar: calendar), "Yesterday")
        XCTAssertEqual(DateText.dayTitle(date(2026, 11, 26), today: today, locale: en, calendar: calendar), "November 26")
        XCTAssertEqual(DateText.shortMonthName(9, locale: es), "sep")
    }

    func testGroupingMatchesDesign() {
        let transactions = TransactionSummary.filtered(sampleTransactions, in: period, filter: .all, searchText: "", locale: es, calendar: calendar)
        let groups = TransactionSummary.groupedByDay(transactions, today: date(2026, 11, 29), locale: es, calendar: calendar)
        XCTAssertEqual(groups.map(\.title), ["Hoy", "Ayer", "26 de noviembre"])
        XCTAssertEqual(groups.map(\.items.count), [1, 2, 2])
    }

    func testFiltersAndSearch() {
        let expenses = TransactionSummary.filtered(sampleTransactions, in: period, filter: .expenses, searchText: "", locale: es, calendar: calendar)
        XCTAssertEqual(expenses.map(\.amount), [186_500, 120_000, 84_000])
        let income = TransactionSummary.filtered(sampleTransactions, in: period, filter: .income, searchText: "", locale: es, calendar: calendar)
        XCTAssertEqual(income.count, 2)
        // Sin tildes ni mayúsculas, por nota o por categoría.
        XCTAssertEqual(TransactionSummary.filtered(sampleTransactions, in: period, filter: .all, searchText: "WORKANA", locale: es, calendar: calendar).count, 1)
        XCTAssertEqual(TransactionSummary.filtered(sampleTransactions, in: period, filter: .all, searchText: "comida", locale: es, calendar: calendar).count, 2)
        // La categoría también se busca por su nombre traducido.
        XCTAssertEqual(TransactionSummary.filtered(sampleTransactions, in: period, filter: .all, searchText: "food", locale: en, calendar: calendar).count, 2)
    }

    func testTotalsAndCategories() {
        let transactions = TransactionSummary.filtered(sampleTransactions, in: period, filter: .all, searchText: "", locale: es, calendar: calendar)
        let totals = TransactionSummary.totals(transactions)
        XCTAssertEqual(totals.income, 6_800_000)
        XCTAssertEqual(totals.expenses, 390_500)
        let categories = TransactionSummary.expensesByCategory(transactions)
        XCTAssertEqual(categories.map(\.category), ["Comida", "Transporte"])
        XCTAssertEqual(categories.first?.total, 270_500)
    }

    func testYearSummary() {
        let summary = TransactionSummary.yearSummary(sampleTransactions, year: 2026, startDay: 20, usePreviousBusinessDay: false, calendar: calendar)
        XCTAssertEqual(summary.periods.count, 12)
        XCTAssertEqual(summary.periods.first?.period.start, calendar.startOfDay(for: date(2026, 1, 20)))
        XCTAssertEqual(summary.periods[9].expenses, 99_000) // 20 oct – 19 nov
        XCTAssertEqual(summary.periods[10].expenses, 390_500) // 20 nov – 19 dic
        XCTAssertEqual(summary.income, 6_800_000)
        XCTAssertEqual(summary.expenses, 489_500)
        XCTAssertEqual(summary.savings, 6_310_500)
    }
}
