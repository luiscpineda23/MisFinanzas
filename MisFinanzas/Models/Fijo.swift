import Foundation
import SwiftData

@Model
final class Fijo {
    /// Identifica sus notificaciones pendientes.
    var uuid = UUID()
    var nombre: String
    /// Monto por pago (no mensualizado).
    var monto: Decimal
    var esIngreso: Bool
    var frecuencia: Frecuencia
    /// Ver `Frecuencia.proxima(dias:)`: mensual [día] · quincenal [d1, d2] · semanal [1–7] · anual [día, mes].
    var dias: [Int]
    var recordatorio: Bool
    /// 1 a 10 (FIJ-09).
    var diasAntes: Int
    @Relationship(deleteRule: .cascade, inverse: \PagoFijo.fijo)
    var pagos: [PagoFijo] = []

    init(nombre: String, monto: Decimal, esIngreso: Bool, frecuencia: Frecuencia = .mensual, dias: [Int],
         recordatorio: Bool = true, diasAntes: Int = 3) {
        self.nombre = nombre
        self.monto = monto
        self.esIngreso = esIngreso
        self.frecuencia = frecuencia
        self.dias = dias
        self.recordatorio = recordatorio
        self.diasAntes = diasAntes
    }

    /// Lo que pesa en un mes: monto × pagos al año / 12.
    var mensual: Decimal { monto * Decimal(frecuencia.pagosPorAno) / 12 }

    func pagado(en p: PeriodoFinanciero.Periodo) -> Bool { pagos.contains { $0.inicioPeriodo == p.inicio } }
}

/// Marca de pagado/recibido de un fijo en un periodo financiero (FIJ-05).
@Model
final class PagoFijo {
    var inicioPeriodo: Date
    var fijo: Fijo?

    init(inicioPeriodo: Date, fijo: Fijo) {
        self.inicioPeriodo = inicioPeriodo
        self.fijo = fijo
    }
}
