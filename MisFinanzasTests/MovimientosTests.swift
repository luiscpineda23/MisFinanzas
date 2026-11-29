import XCTest
@testable import MisFinanzas

@MainActor
final class MovimientosTests: XCTestCase {
    private let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Bogota")!
        return c
    }()

    private func d(_ a: Int, _ m: Int, _ dia: Int, _ h: Int = 12) -> Date {
        cal.date(from: DateComponents(year: a, month: m, day: dia, hour: h))!
    }

    // Los datos de ejemplo de Movimientos.dc.html, con hoy = 29 nov 2026.
    private lazy var datos = [
        Movimiento(monto: 186_500, esIngreso: false, categoria: "Comida", fecha: d(2026, 11, 29), nota: "Mercado"),
        Movimiento(monto: 520_000, esIngreso: true, categoria: "Freelance", fecha: d(2026, 11, 28, 18), nota: "Proyecto Workana"),
        Movimiento(monto: 120_000, esIngreso: false, categoria: "Transporte", fecha: d(2026, 11, 28, 9), nota: "Gasolina"),
        Movimiento(monto: 6_280_000, esIngreso: true, categoria: "Salario", fecha: d(2026, 11, 26)),
        Movimiento(monto: 84_000, esIngreso: false, categoria: "Comida", fecha: d(2026, 11, 26), nota: "Restaurante"),
        Movimiento(monto: 99_000, esIngreso: false, categoria: "Ocio", fecha: d(2026, 11, 19)), // periodo anterior
    ]
    private var periodo: PeriodoFinanciero.Periodo {
        PeriodoFinanciero.periodo(de: d(2026, 11, 29), diaInicio: 20, habilAnterior: false, calendar: cal)
    }

    func testTeclado() {
        XCTAssertEqual(Teclado.presionar("0", "5"), "5")
        XCTAssertEqual(Teclado.presionar("", "000"), "")
        XCTAssertEqual(Teclado.presionar("12", "000"), "12000")
        XCTAssertEqual(Teclado.presionar("1234567890", "1"), "1234567890")
        XCTAssertEqual(Teclado.presionar("123456789", "000"), "123456789")
        XCTAssertEqual(Teclado.presionar("120", "⌫"), "12")
        XCTAssertEqual(Teclado.presionar("", "⌫"), "")
    }

    func testFechas() {
        XCTAssertEqual(Fechas.rango(periodo, calendar: cal), "20 nov – 19 dic")
        XCTAssertEqual(Fechas.rango(periodo, conAno: true, calendar: cal), "20 nov – 19 dic 2026")
        let hoy = d(2026, 11, 29)
        XCTAssertEqual(Fechas.tituloDia(d(2026, 11, 29, 8), hoy: hoy, calendar: cal), "Hoy")
        XCTAssertEqual(Fechas.tituloDia(d(2026, 11, 28), hoy: hoy, calendar: cal), "Ayer")
        XCTAssertEqual(Fechas.tituloDia(d(2026, 11, 26), hoy: hoy, calendar: cal), "26 de noviembre")
    }

    func testAgruparComoElDiseno() {
        let ms = ResumenMovimientos.filtrar(datos, en: periodo, filtro: .todos, busqueda: "", calendar: cal)
        let grupos = ResumenMovimientos.agrupar(ms, hoy: d(2026, 11, 29), calendar: cal)
        XCTAssertEqual(grupos.map(\.titulo), ["Hoy", "Ayer", "26 de noviembre"])
        XCTAssertEqual(grupos.map(\.items.count), [1, 2, 2])
    }

    func testFiltrosYBusqueda() {
        let gastos = ResumenMovimientos.filtrar(datos, en: periodo, filtro: .gastos, busqueda: "", calendar: cal)
        XCTAssertEqual(gastos.map(\.monto), [186_500, 120_000, 84_000])
        let ingresos = ResumenMovimientos.filtrar(datos, en: periodo, filtro: .ingresos, busqueda: "", calendar: cal)
        XCTAssertEqual(ingresos.count, 2)
        // Sin tildes ni mayúsculas, por nota o por categoría.
        XCTAssertEqual(ResumenMovimientos.filtrar(datos, en: periodo, filtro: .todos, busqueda: "WORKANA", calendar: cal).count, 1)
        XCTAssertEqual(ResumenMovimientos.filtrar(datos, en: periodo, filtro: .todos, busqueda: "comida", calendar: cal).count, 2)
    }

    func testTotalesYCategorias() {
        let ms = ResumenMovimientos.filtrar(datos, en: periodo, filtro: .todos, busqueda: "", calendar: cal)
        let t = ResumenMovimientos.totales(ms)
        XCTAssertEqual(t.ingresos, 6_800_000)
        XCTAssertEqual(t.gastos, 390_500)
        let cats = ResumenMovimientos.gastosPorCategoria(ms)
        XCTAssertEqual(cats.map(\.categoria), ["Comida", "Transporte"])
        XCTAssertEqual(cats.first?.total, 270_500)
    }

    func testResumenAnual() {
        let a = ResumenMovimientos.ano(datos, ano: 2026, diaInicio: 20, habilAnterior: false, calendar: cal)
        XCTAssertEqual(a.periodos.count, 12)
        XCTAssertEqual(a.periodos.first?.periodo.inicio, cal.startOfDay(for: d(2026, 1, 20)))
        XCTAssertEqual(a.periodos[9].gastos, 99_000) // 20 oct – 19 nov
        XCTAssertEqual(a.periodos[10].gastos, 390_500) // 20 nov – 19 dic
        XCTAssertEqual(a.ingresos, 6_800_000)
        XCTAssertEqual(a.gastos, 489_500)
        XCTAssertEqual(a.ahorro, 6_310_500)
    }
}
