import XCTest
@testable import MisFinanzas

// Valores esperados calculados con la vista previa JS de docs/disenos/claro/NuevaDeuda.dc.html.
final class InteresTests: XCTestCase {
    func testTasaMensualDesdeEA() {
        XCTAssertEqual(Interes.tasaMensual(0.285, tipo: .ea), 0.0211164218, accuracy: 1e-9)
        XCTAssertEqual(Interes.tasaMensual(0.145, tipo: .ea), 0.0113476210, accuracy: 1e-9)
    }

    func testMVSeUsaDirecta() {
        XCTAssertEqual(Interes.tasaMensual(0.02, tipo: .mv), 0.02)
    }

    func testInteresDelMes() {
        let r = Interes.tasaMensual(0.172, tipo: .ea)
        XCTAssertEqual(Interes.interesDelMes(saldo: 8_400_000, tasaMensual: r), 111_836.1244, accuracy: 0.001)
    }

    func testMesesRestantes() {
        let casos: [(saldo: Double, cuota: Double, ea: Double, meses: Int)] = [
            (25_000_000, 780_000, 0.145, 41),
            (3_200_000, 620_000, 0.285, 6),
            (8_400_000, 380_000, 0.172, 27),
            (830_000, 180_000, 0.126, 5),
        ]
        for c in casos {
            let r = Interes.tasaMensual(c.ea, tipo: .ea)
            XCTAssertEqual(Interes.mesesRestantes(saldo: c.saldo, cuota: c.cuota, tasaMensual: r), c.meses)
        }
        XCTAssertEqual(Interes.mesesRestantes(saldo: 1_000_000, cuota: 100_000, tasaMensual: 0.02), 12)
    }

    func testTasaCero() {
        XCTAssertEqual(Interes.mesesRestantes(saldo: 1_000_000, cuota: 300_000, tasaMensual: 0), 4)
    }

    func testCuotaQueNoCubreIntereses() {
        XCTAssertNil(Interes.mesesRestantes(saldo: 1_000_000, cuota: 10_000, tasaMensual: 0.02))
        XCTAssertNil(Interes.mesesRestantes(saldo: 1_000_000, cuota: 20_000, tasaMensual: 0.02))
    }

    func testSinSaldo() {
        XCTAssertEqual(Interes.mesesRestantes(saldo: 0, cuota: 100_000, tasaMensual: 0.02), 0)
    }
}
