import Foundation
import SwiftData

@Model
final class Movimiento {
    /// Siempre positivo; el signo lo da `esIngreso`.
    var monto: Decimal
    var esIngreso: Bool
    var categoria: String
    var fecha: Date
    var nota: String
    /// Si se registró en otra moneda: el monto como se ingresó, su moneda y cuánto valía 1 en la base (MON-02).
    /// `monto` ya está convertido, así que los totales no cambian cuando cambian las tasas.
    var montoOriginal: Decimal?
    var monedaOriginal: String?
    var tasaUsada: Decimal?

    init(monto: Decimal, esIngreso: Bool, categoria: String, fecha: Date = .now, nota: String = "") {
        self.monto = monto
        self.esIngreso = esIngreso
        self.categoria = categoria
        self.fecha = fecha
        self.nota = nota
    }

    /// Positivo para ingresos, negativo para gastos.
    var montoConSigno: Decimal { esIngreso ? monto : -monto }

    // MOV-02, en el orden de NuevoMovimiento.dc.html.
    static let categoriasGasto = ["Comida", "Transporte", "Vivienda", "Salud", "Ocio", "Educación", "Servicios", "Otros"]
    static let categoriasIngreso = ["Salario", "Freelance", "Ventas", "Intereses", "Regalo", "Reembolso", "Arriendo", "Otros"]
}
