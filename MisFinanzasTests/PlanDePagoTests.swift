import XCTest
@testable import MisFinanzas

// Valores esperados calculados con simulate() de docs/disenos/claro/BolaDeNieve.dc.html.
final class PlanDePagoTests: XCTestCase {
    private let deudas = [
        PlanDePago.Deuda(nombre: "Tarjeta Visa", saldo: 3_200_000, tasaMensual: Interes.tasaMensual(0.285, tipo: .ea), cuota: 620_000),
        PlanDePago.Deuda(nombre: "Préstamo del banco", saldo: 8_400_000, tasaMensual: Interes.tasaMensual(0.172, tipo: .ea), cuota: 380_000),
        PlanDePago.Deuda(nombre: "Celular", saldo: 830_000, tasaMensual: Interes.tasaMensual(0.126, tipo: .ea), cuota: 180_000),
    ]

    private func orden(_ r: PlanDePago.Resultado) -> [String] { r.orden.map(\.nombre) }
    private func meses(_ r: PlanDePago.Resultado) -> [Int] { r.orden.map(\.mesFinal) }

    func testAvalanchaConExtra() {
        let r = PlanDePago.simular(deudas, estrategia: .avalancha, extra: 200_000)
        XCTAssertEqual(r.meses, 10)
        XCTAssertEqual(r.intereses, 963_857.9284, accuracy: 0.01)
        XCTAssertEqual(orden(r), ["Tarjeta Visa", "Préstamo del banco", "Celular"])
        XCTAssertEqual(meses(r), [5, 10, 5])
    }

    func testBolaDeNieveConExtra() {
        let r = PlanDePago.simular(deudas, estrategia: .bolaDeNieve, extra: 200_000)
        XCTAssertEqual(r.meses, 10)
        XCTAssertEqual(r.intereses, 976_766.5048, accuracy: 0.01)
        XCTAssertEqual(orden(r), ["Celular", "Tarjeta Visa", "Préstamo del banco"])
        XCTAssertEqual(meses(r), [3, 5, 10])
    }

    func testSinExtraReasignaCuotasLiberadas() {
        let r = PlanDePago.simular(deudas, estrategia: .avalancha, extra: 0)
        XCTAssertEqual(r.meses, 12)
        XCTAssertEqual(r.intereses, 1_138_398.6136, accuracy: 0.01)
        XCTAssertEqual(meses(r), [6, 12, 5])
    }

    func testTopeDe240Meses() {
        // La cuota no alcanza a cubrir el interés: la deuda nunca termina.
        let r = PlanDePago.simular([.init(nombre: "X", saldo: 1_000_000, tasaMensual: 0.05, cuota: 10_000)], estrategia: .avalancha, extra: 0)
        XCTAssertEqual(r.meses, 240)
        XCTAssertEqual(r.orden.first?.mesFinal, 0)
    }

    func testSinDeudas() {
        let r = PlanDePago.simular([], estrategia: .bolaDeNieve, extra: 100_000)
        XCTAssertEqual(r.meses, 0)
        XCTAssertEqual(r.intereses, 0)
    }
}
