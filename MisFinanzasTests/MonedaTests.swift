import XCTest
@testable import MisFinanzas

final class MonedaTests: XCTestCase {
    // El formato nativo separa con espacio duro (U+00A0).
    private func plano(_ s: String) -> String { s.replacingOccurrences(of: "\u{00A0}", with: " ") }

    func testCOPSinDecimales() {
        XCTAssertEqual(plano(Decimal(2_450_000).moneda()), "$ 2.450.000")
    }

    func testSignos() {
        XCTAssertEqual(plano(Decimal(520_000).monedaConSigno()), "+ $ 520.000")
        XCTAssertEqual(plano(Decimal(-186_500).monedaConSigno()), "− $ 186.500")
    }
}
