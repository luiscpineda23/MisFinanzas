import SwiftData
import XCTest
@testable import MisFinanzas

@MainActor
final class InicioTests: XCTestCase {
    private let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Bogota")!
        return c
    }()

    private func d(_ a: Int, _ m: Int, _ dia: Int) -> Date {
        cal.date(from: DateComponents(year: a, month: m, day: dia, hour: 12))!
    }

    func testProximosPagosComoElDiseno() throws {
        let c = Semilla.contenedorDePrueba()
        let ctx = c.mainContext
        let hoy = d(2026, 11, 29)
        let periodo = PeriodoFinanciero.periodo(de: hoy, diaInicio: 20, habilAnterior: false, calendar: cal)
        let arriendo = Fijo(nombre: "Arriendo", monto: 1_400_000, esIngreso: false, dias: [2])
        let internet = Fijo(nombre: "Internet", monto: 95_000, esIngreso: false, dias: [5])
        let salario = Fijo(nombre: "Salario", monto: 6_280_000, esIngreso: true, dias: [1])
        let gimnasio = Fijo(nombre: "Gimnasio", monto: 120_000, esIngreso: false, dias: [1])
        let visa = Deuda(nombre: "Tarjeta Visa", saldo: 3_200_000, cuota: 620_000, tasa: 0.285, diaPago: 8, tipo: nil)
        let pagada = Deuda(nombre: "Celular", saldo: 830_000, cuota: 180_000, tasa: 0.126, diaPago: 15, tipo: nil)
        for x in [arriendo, internet, salario, gimnasio] { ctx.insert(x) }
        ctx.insert(visa)
        ctx.insert(pagada)
        // Gimnasio ya se pagó en este periodo y la cuota del celular ya se registró.
        ctx.insert(PagoFijo(inicioPeriodo: periodo.inicio, fijo: gimnasio))
        pagada.registrarPago(d(2026, 11, 25))
        try ctx.save()

        let r = ResumenInicio.proximosPagos(fijos: [arriendo, internet, salario, gimnasio], deudas: [visa, pagada],
                                            periodo: periodo, hoy: hoy, calendar: cal)
        // Sin ingresos ni lo ya pagado, ordenados por fecha: 2, 5 y 8 de diciembre.
        XCTAssertEqual(r.map(\.nombre), ["Arriendo", "Internet", "Tarjeta Visa"])
        XCTAssertEqual(r.map(\.esDeuda), [false, false, true])
        XCTAssertEqual(r.last?.monto, 620_000)
    }

    func testCuotaFinalEsElSaldoRestante() {
        let d = Deuda(nombre: "Casi pagada", saldo: 50_000, cuota: 180_000, tasa: 0, diaPago: 15, tipo: nil)
        let periodo = PeriodoFinanciero.periodo(de: .now, diaInicio: 1, habilAnterior: false, calendar: cal)
        XCTAssertEqual(ResumenInicio.proximosPagos(fijos: [], deudas: [d], periodo: periodo, calendar: cal).first?.monto, 50_000)
    }
}
