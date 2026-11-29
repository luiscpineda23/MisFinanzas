import XCTest
@testable import MisFinanzas

final class PeriodoFinancieroTests: XCTestCase {
    private let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Bogota")!
        return c
    }()

    private func d(_ a: Int, _ m: Int, _ dia: Int) -> Date {
        cal.date(from: DateComponents(year: a, month: m, day: dia))!
    }

    // Calendario oficial de festivos de Colombia 2026 (19, con la Virgen de Chiquinquirá el 13 jul).
    func testFestivos2026() {
        let esperados = [
            d(2026, 1, 1), d(2026, 1, 12), d(2026, 3, 23), d(2026, 4, 2), d(2026, 4, 3), d(2026, 5, 1),
            d(2026, 5, 18), d(2026, 6, 8), d(2026, 6, 15), d(2026, 6, 29), d(2026, 7, 13), d(2026, 7, 20), d(2026, 8, 7),
            d(2026, 8, 17), d(2026, 10, 12), d(2026, 11, 2), d(2026, 11, 16), d(2026, 12, 8), d(2026, 12, 25),
        ]
        XCTAssertEqual(FestivosColombia.festivos(2026, calendar: cal), esperados)
    }

    func testChiquinquiraSoloDesde2026() {
        XCTAssertFalse(FestivosColombia.esFestivo(d(2025, 7, 14), calendar: cal))
        XCTAssertTrue(FestivosColombia.esFestivo(d(2027, 7, 12), calendar: cal))
    }

    func testPeriodoDelDiseno() {
        // Perfil.dc.html: hoy 29 nov 2026, inicio el 20 → "20 nov – 19 dic".
        let p = PeriodoFinanciero.periodo(de: d(2026, 11, 29), diaInicio: 20, habilAnterior: false, calendar: cal)
        XCTAssertEqual(p.inicio, d(2026, 11, 20))
        XCTAssertEqual(p.fin, d(2026, 12, 19))
    }

    func testAntesDelDiaDeInicioEsElPeriodoAnterior() {
        let p = PeriodoFinanciero.periodo(de: d(2026, 11, 19), diaInicio: 20, habilAnterior: false, calendar: cal)
        XCTAssertEqual(p.inicio, d(2026, 10, 20))
        XCTAssertEqual(p.fin, d(2026, 11, 19))
    }

    func testDiaHabilAnteriorPorFinDeSemana() {
        // 20 dic 2026 es domingo → el periodo empieza el viernes 18.
        let p = PeriodoFinanciero.periodo(de: d(2026, 12, 18), diaInicio: 20, habilAnterior: true, calendar: cal)
        XCTAssertEqual(p.inicio, d(2026, 12, 18))
        XCTAssertEqual(p.fin, d(2027, 1, 19))
        // Y el periodo anterior termina el jueves 17.
        let previo = PeriodoFinanciero.periodo(de: d(2026, 12, 17), diaInicio: 20, habilAnterior: true, calendar: cal)
        XCTAssertEqual(previo.fin, d(2026, 12, 17))
    }

    func testDiaHabilAnteriorPorFestivo() {
        // 12 oct 2026 (lunes) es festivo → el periodo empieza el viernes 9.
        let p = PeriodoFinanciero.periodo(de: d(2026, 10, 10), diaInicio: 12, habilAnterior: true, calendar: cal)
        XCTAssertEqual(p.inicio, d(2026, 10, 9))
    }

    func testInicioAjustadoQueCaeEnElMesAnterior() {
        // 1 ago 2026 es sábado → el periodo de agosto empieza el viernes 31 de julio.
        let p = PeriodoFinanciero.periodo(de: d(2026, 7, 31), diaInicio: 1, habilAnterior: true, calendar: cal)
        XCTAssertEqual(p.inicio, d(2026, 7, 31))
    }

    func testPeriodosAnteriores() {
        let ps = PeriodoFinanciero.periodos(hasta: d(2026, 11, 29), cantidad: 3, diaInicio: 20, habilAnterior: false, calendar: cal)
        XCTAssertEqual(ps.map(\.inicio), [d(2026, 11, 20), d(2026, 10, 20), d(2026, 9, 20)])
    }

    func testMoverDiaDaLaVuelta() {
        XCTAssertEqual(PeriodoFinanciero.moverDia(1, -1), 28)
        XCTAssertEqual(PeriodoFinanciero.moverDia(28, 1), 1)
        XCTAssertEqual(PeriodoFinanciero.moverDia(20, 1), 21)
    }

    func testTextoProximoPeriodo() {
        // Perfil.dc.html: inicio el 20, hoy 29 nov → empieza en 21 días (20 dic).
        let p = PeriodoFinanciero.periodo(de: d(2026, 11, 29), diaInicio: 20, habilAnterior: false, calendar: cal)
        XCTAssertEqual(PeriodoFinanciero.textoProximo(de: p, hoy: d(2026, 11, 29), calendar: cal),
                       "Tu próximo periodo empieza en 21 días (20 dic)")
        let manana = PeriodoFinanciero.periodo(de: d(2026, 12, 19), diaInicio: 20, habilAnterior: false, calendar: cal)
        XCTAssertEqual(PeriodoFinanciero.textoProximo(de: manana, hoy: d(2026, 12, 19), calendar: cal),
                       "Tu próximo periodo empieza en 1 día (20 dic)")
    }
}
