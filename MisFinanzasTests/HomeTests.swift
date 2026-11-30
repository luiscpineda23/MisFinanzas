import SwiftData
import XCTest
@testable import MisFinanzas

@MainActor
final class HomeTests: XCTestCase {
    private let calendar: Calendar = {
        var container = Calendar(identifier: .gregorian)
        container.timeZone = TimeZone(identifier: "America/Bogota")!
        return container
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    func testUpcomingPaymentsMatchDesign() throws {
        let container = SeedData.inMemoryContainer()
        let context = container.mainContext
        let today = date(2026, 11, 29)
        let period = FinancialPeriod.period(of: today, startDay: 20, usePreviousBusinessDay: false, calendar: calendar)
        let rent = FixedItem(name: "Arriendo", amount: 1_400_000, isIncome: false, days: [2])
        let internet = FixedItem(name: "Internet", amount: 95_000, isIncome: false, days: [5])
        let salary = FixedItem(name: "Salario", amount: 6_280_000, isIncome: true, days: [1])
        let gym = FixedItem(name: "Gimnasio", amount: 120_000, isIncome: false, days: [1])
        let creditCard = Debt(name: "Tarjeta Visa", balance: 3_200_000, installment: 620_000, rate: 0.285, paymentDay: 8, debtType: nil)
        let paidDebt = Debt(name: "Celular", balance: 830_000, installment: 180_000, rate: 0.126, paymentDay: 15, debtType: nil)
        for item in [rent, internet, salary, gym] { context.insert(item) }
        context.insert(creditCard)
        context.insert(paidDebt)
        // Gimnasio ya se pagó en este periodo y la cuota del celular ya se registró.
        context.insert(FixedPayment(periodStart: period.start, fixedItem: gym))
        paidDebt.recordPayment(date(2026, 11, 25))
        try context.save()

        let upcoming = HomeSummary.upcomingPayments(fixedItems: [rent, internet, salary, gym], debts: [creditCard, paidDebt],
                                                    period: period, today: today, calendar: calendar)
        // Sin ingresos ni lo ya pagado, ordenados por fecha: 2, 5 y 8 de diciembre.
        XCTAssertEqual(upcoming.map(\.name), ["Arriendo", "Internet", "Tarjeta Visa"])
        XCTAssertEqual(upcoming.map(\.isDebt), [false, false, true])
        XCTAssertEqual(upcoming.last?.amount, 620_000)
    }

    func testFinalInstallmentIsRemainingBalance() {
        let debt = Debt(name: "Casi pagada", balance: 50_000, installment: 180_000, rate: 0, paymentDay: 15, debtType: nil)
        let period = FinancialPeriod.period(of: .now, startDay: 1, usePreviousBusinessDay: false, calendar: calendar)
        XCTAssertEqual(HomeSummary.upcomingPayments(fixedItems: [], debts: [debt], period: period, calendar: calendar).first?.amount, 50_000)
    }
}
