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

    func testEtiquetas() {
        XCTAssertEqual(ResumenFijos.etiquetaDia(.mensual, dias: [5]), "Día 5")
        XCTAssertEqual(ResumenFijos.etiquetaDia(.quincenal, dias: [5, 20]), "Días 5 y 20")
        XCTAssertEqual(ResumenFijos.etiquetaDia(.semanal, dias: [7]), "Domingo")
        XCTAssertEqual(ResumenFijos.etiquetaDia(.anual, dias: [15, 3]), "15 mar")
        let hoy = d(2026, 11, 29)
        XCTAssertEqual(ResumenFijos.cuando(hoy, hoy: hoy, calendar: cal), "Hoy")
        XCTAssertEqual(ResumenFijos.cuando(d(2026, 11, 30), hoy: hoy, calendar: cal), "En 1 día")
        XCTAssertEqual(ResumenFijos.cuando(d(2026, 12, 5), hoy: hoy, calendar: cal), "En 6 días")
    }

    func testAvisos() {
        let ahora = cal.date(from: DateComponents(year: 2026, month: 11, day: 29, hour: 12))!
        let nueve = { (a: Int, m: Int, dia: Int) in self.cal.date(from: DateComponents(year: a, month: m, day: dia, hour: 9))! }
        // Pago el 5 de dic con aviso 3 días antes → 2 dic a las 9:00, y luego el de enero.
        let r = ResumenFijos.avisos(.mensual, dias: [5], diasAntes: 3, desde: ahora, calendar: cal)
        XCTAssertEqual(r.map(\.aviso), [nueve(2026, 12, 2), nueve(2027, 1, 2)])
        XCTAssertEqual(r.map(\.pago), [d(2026, 12, 5), d(2027, 1, 5)])
        // El aviso del pago del 1 de dic (28 nov) ya pasó: se salta a enero.
        XCTAssertEqual(ResumenFijos.avisos(.mensual, dias: [1], diasAntes: 3, desde: ahora, cantidad: 1, calendar: cal).map(\.pago), [d(2027, 1, 1)])
        // Un pago ya marcado en el periodo no genera aviso.
        let omitido = ResumenFijos.avisos(.mensual, dias: [5], diasAntes: 3, desde: ahora, cantidad: 1,
                                          omitir: { $0 == self.d(2026, 12, 5) }, calendar: cal)
        XCTAssertEqual(omitido.map(\.pago), [d(2027, 1, 5)])
    }
}
