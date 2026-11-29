import XCTest
@testable import MisFinanzas

final class FijosTests: XCTestCase {
    private let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Bogota")!
        return c
    }()

    private func d(_ a: Int, _ m: Int, _ dia: Int) -> Date {
        cal.date(from: DateComponents(year: a, month: m, day: dia))!
    }

    func testPagosPorAno() {
        XCTAssertEqual(Frecuencia.mensual.pagosPorAno, 12)
        XCTAssertEqual(Frecuencia.quincenal.pagosPorAno, 24)
        XCTAssertEqual(Frecuencia.semanal.pagosPorAno, 52)
        XCTAssertEqual(Frecuencia.anual.pagosPorAno, 1)
    }

    func testMensualizadoYAnual() {
        XCTAssertEqual(Frecuencia.quincenal.mensualizado(100_000), 200_000)
        XCTAssertEqual(Frecuencia.mensual.anual(120_000), 1_440_000)
    }

    func testPorcentajeDeIngresos() {
        // NuevoFijo.dc.html: 120.000 mensual con 6.280.000 de ingresos fijos → 1,9 %.
        XCTAssertEqual(Frecuencia.porcentaje(120_000, de: 6_280_000), 0.0191, accuracy: 0.0001)
        XCTAssertEqual(Frecuencia.porcentaje(1, de: 0), 0)
    }

    func testProximaFechaMensual() {
        XCTAssertEqual(Frecuencia.mensual.proxima(dias: [5], desde: d(2026, 11, 29), calendar: cal), d(2026, 12, 5))
        XCTAssertEqual(Frecuencia.mensual.proxima(dias: [29], desde: d(2026, 11, 29), calendar: cal), d(2026, 11, 29))
        // Día 31 en un mes de 30 días → último día del mes.
        XCTAssertEqual(Frecuencia.mensual.proxima(dias: [31], desde: d(2026, 11, 1), calendar: cal), d(2026, 11, 30))
        XCTAssertEqual(Frecuencia.mensual.proxima(dias: [30], desde: d(2027, 2, 1), calendar: cal), d(2027, 2, 28))
    }

    func testProximaFechaQuincenal() {
        XCTAssertEqual(Frecuencia.quincenal.proxima(dias: [5, 20], desde: d(2026, 11, 10), calendar: cal), d(2026, 11, 20))
        XCTAssertEqual(Frecuencia.quincenal.proxima(dias: [5, 20], desde: d(2026, 11, 21), calendar: cal), d(2026, 12, 5))
    }

    func testProximaFechaSemanal() {
        // 1 = lunes. 29 nov 2026 es domingo → el próximo lunes es el 30.
        XCTAssertEqual(Frecuencia.semanal.proxima(dias: [1], desde: d(2026, 11, 29), calendar: cal), d(2026, 11, 30))
        XCTAssertEqual(Frecuencia.semanal.proxima(dias: [7], desde: d(2026, 11, 29), calendar: cal), d(2026, 11, 29))
    }

    func testProximaFechaAnual() {
        // Anual usa [día, mes].
        XCTAssertEqual(Frecuencia.anual.proxima(dias: [15, 3], desde: d(2026, 11, 29), calendar: cal), d(2027, 3, 15))
    }
}
