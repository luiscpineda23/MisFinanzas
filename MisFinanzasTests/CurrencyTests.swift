import XCTest
@testable import MisFinanzas

final class CurrencyTests: XCTestCase {
    // El formato nativo separa con espacio duro (U+00A0).
    private func normalizedSpaces(_ text: String) -> String { text.replacingOccurrences(of: "\u{00A0}", with: " ") }

    func testCOPWithoutDecimals() {
        XCTAssertEqual(normalizedSpaces(Decimal(2_450_000).currency()), "$ 2.450.000")
    }

    func testSigns() {
        XCTAssertEqual(normalizedSpaces(Decimal(520_000).signedCurrency()), "+ $ 520.000")
        XCTAssertEqual(normalizedSpaces(Decimal(-186_500).signedCurrency()), "− $ 186.500")
    }
}
