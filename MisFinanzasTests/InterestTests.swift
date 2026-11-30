import XCTest
@testable import MisFinanzas

// Valores esperados calculados con la vista previa JS de docs/disenos/claro/NuevaDeuda.dc.html.
final class InterestTests: XCTestCase {
    func testMonthlyRateFromEA() {
        XCTAssertEqual(Interest.monthlyRate(0.285, rateType: .ea), 0.0211164218, accuracy: 1e-9)
        XCTAssertEqual(Interest.monthlyRate(0.145, rateType: .ea), 0.0113476210, accuracy: 1e-9)
    }

    func testMVIsUsedAsIs() {
        XCTAssertEqual(Interest.monthlyRate(0.02, rateType: .mv), 0.02)
    }

    func testMonthlyInterest() {
        let monthlyRate = Interest.monthlyRate(0.172, rateType: .ea)
        XCTAssertEqual(Interest.monthlyInterest(balance: 8_400_000, monthlyRate: monthlyRate), 111_836.1244, accuracy: 0.001)
    }

    func testRemainingMonths() {
        let cases: [(balance: Double, installment: Double, ea: Double, months: Int)] = [
            (25_000_000, 780_000, 0.145, 41),
            (3_200_000, 620_000, 0.285, 6),
            (8_400_000, 380_000, 0.172, 27),
            (830_000, 180_000, 0.126, 5),
        ]
        for testCase in cases {
            let monthlyRate = Interest.monthlyRate(testCase.ea, rateType: .ea)
            XCTAssertEqual(Interest.remainingMonths(balance: testCase.balance, installment: testCase.installment, monthlyRate: monthlyRate), testCase.months)
        }
        XCTAssertEqual(Interest.remainingMonths(balance: 1_000_000, installment: 100_000, monthlyRate: 0.02), 12)
    }

    func testZeroRate() {
        XCTAssertEqual(Interest.remainingMonths(balance: 1_000_000, installment: 300_000, monthlyRate: 0), 4)
    }

    func testInstallmentNotCoveringInterest() {
        XCTAssertNil(Interest.remainingMonths(balance: 1_000_000, installment: 10_000, monthlyRate: 0.02))
        XCTAssertNil(Interest.remainingMonths(balance: 1_000_000, installment: 20_000, monthlyRate: 0.02))
    }

    func testNoBalance() {
        XCTAssertEqual(Interest.remainingMonths(balance: 0, installment: 100_000, monthlyRate: 0.02), 0)
    }
}
