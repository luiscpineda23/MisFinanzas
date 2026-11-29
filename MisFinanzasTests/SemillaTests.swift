import SwiftData
import XCTest
@testable import MisFinanzas

@MainActor
final class SemillaTests: XCTestCase {
    func testCargaUnaSolaVez() throws {
        let c = Semilla.contenedorDePrueba()
        try Semilla.cargar(en: c.mainContext)
        XCTAssertEqual(try c.mainContext.fetchCount(FetchDescriptor<Ajustes>()), 1)
        XCTAssertEqual(try c.mainContext.fetchCount(FetchDescriptor<TipoDeuda>()), 7)
    }

    func testUsosDeTipoYPorcentajeDeDeuda() throws {
        let c = Semilla.contenedorDePrueba() // el contexto no retiene su contenedor
        let ctx = c.mainContext
        let visa = try ctx.fetch(FetchDescriptor<TipoDeuda>(predicate: #Predicate { $0.nombre == "Tarjeta de crédito" })).first!
        let d = Deuda(nombre: "Visa", saldo: 3_200_000, cuota: 620_000, tasa: 0.285, diaPago: 8, tipo: visa)
        ctx.insert(d)
        try ctx.save()
        XCTAssertEqual(visa.deudas.count, 1)
        XCTAssertEqual(d.tasaMensual, 0.0211164218, accuracy: 1e-9)
        XCTAssertEqual(d.paraPlan.saldo, 3_200_000)
    }

    func testIniciales() {
        let a = Ajustes()
        XCTAssertEqual(a.iniciales, "?")
        a.nombre = "  luis carlos pineda "
        XCTAssertEqual(a.iniciales, "LC")
    }
}
