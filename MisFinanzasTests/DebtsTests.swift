import XCTest
@testable import MisFinanzas

@MainActor
final class DebtsTests: XCTestCase {
    // Préstamo del banco de los diseños: 8.400.000, cuota 380.000, 17,2 % EA → 27 cuotas.
    private let loanRate = Interest.monthlyRate(0.172, rateType: .ea)

    func testProjectedBalanceMatchesDesign() {
        let points = DebtSummary.chartPoints(balance: 8_400_000, installment: 380_000, monthlyRate: loanRate)
        // DetalleDeuda.dc.html: Hoy, may 27, nov 27, may 28, nov 28, feb 29 → meses 0, 6, 12, 18, 24, 27.
        XCTAssertEqual(points.map(\.month), [0, 6, 12, 18, 24, 27])
        XCTAssertEqual(points.first?.balance, 8_400_000)
        XCTAssertEqual(points.last?.balance, 0)
        XCTAssertTrue(zip(points, points.dropFirst()).allSatisfy { $0.balance > $1.balance })
    }

    func testShortProjectedBalance() {
        // 3 cuotas: todas las barras, sin repetir el final.
        XCTAssertEqual(DebtSummary.chartPoints(balance: 300_000, installment: 100_000, monthlyRate: 0).map(\.month), [0, 1, 2, 3])
        // La cuota no cubre el interés: no hay proyección.
        XCTAssertTrue(DebtSummary.chartPoints(balance: 1_000_000, installment: 10_000, monthlyRate: 0.02).isEmpty)
    }

    func testRecordPayment() {
        let debt = Debt(name: "Préstamo", balance: 8_400_000, installment: 380_000, rate: 0.172, paymentDay: 22, debtType: nil)
        XCTAssertEqual(debt.monthlyInterest.double, 111_836.5, accuracy: 1)
        debt.recordPayment()
        XCTAssertEqual(debt.balance.double, 8_131_836.5, accuracy: 1)
        XCTAssertEqual(debt.initialBalance, 8_400_000)
        // La última cuota deja el saldo en 0, no negativo.
        let nearlyPaid = Debt(name: "Celular", balance: 100_000, installment: 180_000, rate: 0, paymentDay: 1, debtType: nil)
        nearlyPaid.recordPayment()
        XCTAssertEqual(nearlyPaid.balance, 0)
    }

    func testPriorityOrder() {
        let debts = [PayoffPlan.Debt(name: "Visa", balance: 3_200_000, monthlyRate: 0.021, installment: 620_000),
                     PayoffPlan.Debt(name: "Préstamo", balance: 8_400_000, monthlyRate: 0.0133, installment: 380_000),
                  PayoffPlan.Debt(name: "Celular", balance: 830_000, monthlyRate: 0.0099, installment: 180_000)]
        XCTAssertEqual(PayoffPlan.priorityOrder(debts, .avalanche), [0, 1, 2])
        XCTAssertEqual(PayoffPlan.priorityOrder(debts, .snowball), [2, 0, 1])
    }

    func testTexts() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Bogota")!
        let today = calendar.date(from: DateComponents(year: 2026, month: 11, day: 29))!
        XCTAssertEqual(DebtSummary.monthLabel(27, from: today, locale: es, calendar: calendar), "feb 2029")
        XCTAssertEqual(DebtSummary.monthLabel(6, from: today, abbreviated: true, locale: es, calendar: calendar), "may 27")
        XCTAssertEqual(DebtSummary.percentText(0.285, locale: es), "28,5%")
        XCTAssertEqual(DebtSummary.percentText(loanRate, decimals: 2, locale: es), "1,33%")
        XCTAssertEqual(DebtSummary.percentText(0, locale: es), "0%")
        XCTAssertEqual(DebtSummary.normalized(" Vehículo "), "vehiculo")
        XCTAssertEqual(DebtSummary.monthLabel(27, from: today, locale: en, calendar: calendar), "Feb 2029")
        XCTAssertEqual(DebtSummary.percentText(0.285, locale: en), "28.5%")
        // Los tipos predeterminados se guardan en español y se muestran traducidos; los del usuario quedan igual.
        XCTAssertEqual("Tarjeta de crédito".translated(en), "Credit card")
        XCTAssertEqual("Tarjeta de crédito".translated(es), "Tarjeta de crédito")
        XCTAssertEqual("Crédito del ICETEX".translated(en), "Crédito del ICETEX")
    }
}
