import XCTest
@testable import MisFinanzas

// Valores esperados calculados con simulate() de docs/disenos/claro/BolaDeNieve.dc.html.
final class PayoffPlanTests: XCTestCase {
    private let debts = [
        PayoffPlan.Debt(name: "Tarjeta Visa", balance: 3_200_000, monthlyRate: Interest.monthlyRate(0.285, rateType: .ea), installment: 620_000),
        PayoffPlan.Debt(name: "Préstamo del banco", balance: 8_400_000, monthlyRate: Interest.monthlyRate(0.172, rateType: .ea), installment: 380_000),
        PayoffPlan.Debt(name: "Celular", balance: 830_000, monthlyRate: Interest.monthlyRate(0.126, rateType: .ea), installment: 180_000),
    ]

    private func names(_ outcome: PayoffPlan.Outcome) -> [String] { outcome.order.map(\.name) }
    private func payoffMonths(_ outcome: PayoffPlan.Outcome) -> [Int] { outcome.order.map(\.payoffMonth) }

    func testAvalancheWithExtra() {
        let outcome = PayoffPlan.simulate(debts, strategy: .avalanche, extra: 200_000)
        XCTAssertEqual(outcome.months, 10)
        XCTAssertEqual(outcome.totalInterest, 963_857.9284, accuracy: 0.01)
        XCTAssertEqual(names(outcome), ["Tarjeta Visa", "Préstamo del banco", "Celular"])
        XCTAssertEqual(payoffMonths(outcome), [5, 10, 5])
    }

    func testSnowballWithExtra() {
        let outcome = PayoffPlan.simulate(debts, strategy: .snowball, extra: 200_000)
        XCTAssertEqual(outcome.months, 10)
        XCTAssertEqual(outcome.totalInterest, 976_766.5048, accuracy: 0.01)
        XCTAssertEqual(names(outcome), ["Celular", "Tarjeta Visa", "Préstamo del banco"])
        XCTAssertEqual(payoffMonths(outcome), [3, 5, 10])
    }

    func testWithoutExtraReassignsFreedInstallments() {
        let outcome = PayoffPlan.simulate(debts, strategy: .avalanche, extra: 0)
        XCTAssertEqual(outcome.months, 12)
        XCTAssertEqual(outcome.totalInterest, 1_138_398.6136, accuracy: 0.01)
        XCTAssertEqual(payoffMonths(outcome), [6, 12, 5])
    }

    func testLimitOf240Months() {
        // La cuota no alcanza a cubrir el interés: la deuda nunca termina.
        let outcome = PayoffPlan.simulate([.init(name: "X", balance: 1_000_000, monthlyRate: 0.05, installment: 10_000)], strategy: .avalanche, extra: 0)
        XCTAssertEqual(outcome.months, 240)
        XCTAssertEqual(outcome.order.first?.payoffMonth, 0)
    }

    func testNoDebts() {
        let outcome = PayoffPlan.simulate([], strategy: .snowball, extra: 100_000)
        XCTAssertEqual(outcome.months, 0)
        XCTAssertEqual(outcome.totalInterest, 0)
    }
}
