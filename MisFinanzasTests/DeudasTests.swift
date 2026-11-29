import XCTest
@testable import MisFinanzas

@MainActor
final class DeudasTests: XCTestCase {
    // Préstamo del banco de los diseños: 8.400.000, cuota 380.000, 17,2 % EA → 27 cuotas.
    private let r = Interes.tasaMensual(0.172, tipo: .ea)

    func testSaldoProyectadoComoElDiseno() {
        let p = ResumenDeudas.puntos(saldo: 8_400_000, cuota: 380_000, tasaMensual: r)
        // DetalleDeuda.dc.html: Hoy, may 27, nov 27, may 28, nov 28, feb 29 → meses 0, 6, 12, 18, 24, 27.
        XCTAssertEqual(p.map(\.mes), [0, 6, 12, 18, 24, 27])
        XCTAssertEqual(p.first?.saldo, 8_400_000)
        XCTAssertEqual(p.last?.saldo, 0)
        XCTAssertTrue(zip(p, p.dropFirst()).allSatisfy { $0.saldo > $1.saldo })
    }

    func testSaldoProyectadoCorto() {
        // 3 cuotas: todas las barras, sin repetir el final.
        XCTAssertEqual(ResumenDeudas.puntos(saldo: 300_000, cuota: 100_000, tasaMensual: 0).map(\.mes), [0, 1, 2, 3])
        // La cuota no cubre el interés: no hay proyección.
        XCTAssertTrue(ResumenDeudas.puntos(saldo: 1_000_000, cuota: 10_000, tasaMensual: 0.02).isEmpty)
    }

    func testRegistrarPago() {
        let d = Deuda(nombre: "Préstamo", saldo: 8_400_000, cuota: 380_000, tasa: 0.172, diaPago: 22, tipo: nil)
        XCTAssertEqual(d.interesDelMes.double, 111_836.5, accuracy: 1)
        d.registrarPago()
        XCTAssertEqual(d.saldo.double, 8_131_836.5, accuracy: 1)
        XCTAssertEqual(d.montoInicial, 8_400_000)
        // La última cuota deja el saldo en 0, no negativo.
        let corta = Deuda(nombre: "Celular", saldo: 100_000, cuota: 180_000, tasa: 0, diaPago: 1, tipo: nil)
        corta.registrarPago()
        XCTAssertEqual(corta.saldo, 0)
    }

    func testPrioridad() {
        let ds = [PlanDePago.Deuda(nombre: "Visa", saldo: 3_200_000, tasaMensual: 0.021, cuota: 620_000),
                  PlanDePago.Deuda(nombre: "Préstamo", saldo: 8_400_000, tasaMensual: 0.0133, cuota: 380_000),
                  PlanDePago.Deuda(nombre: "Celular", saldo: 830_000, tasaMensual: 0.0099, cuota: 180_000)]
        XCTAssertEqual(PlanDePago.prioridad(ds, .avalancha), [0, 1, 2])
        XCTAssertEqual(PlanDePago.prioridad(ds, .bolaDeNieve), [2, 0, 1])
    }

    func testTextos() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "America/Bogota")!
        let hoy = cal.date(from: DateComponents(year: 2026, month: 11, day: 29))!
        XCTAssertEqual(ResumenDeudas.mes(27, desde: hoy, calendar: cal), "feb 2029")
        XCTAssertEqual(ResumenDeudas.mes(6, desde: hoy, corto: true, calendar: cal), "may 27")
        XCTAssertEqual(ResumenDeudas.porcentaje(0.285), "28,5%")
        XCTAssertEqual(ResumenDeudas.porcentaje(r, decimales: 2), "1,33%")
        XCTAssertEqual(ResumenDeudas.porcentaje(0), "0%")
        XCTAssertEqual(ResumenDeudas.normalizar(" Vehículo "), "vehiculo")
    }
}
