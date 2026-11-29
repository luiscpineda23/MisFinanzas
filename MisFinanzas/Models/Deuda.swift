import Foundation
import SwiftData

@Model
final class Deuda {
    var nombre: String
    var saldo: Decimal
    /// Saldo al registrarla; base del "% pagado" (DEU-10).
    var montoInicial: Decimal
    var cuota: Decimal
    /// Fracción (0,172 = 17,2 %).
    var tasa: Double
    var tipoTasa: TipoTasa
    var diaPago: Int
    var recordatorio: Bool
    var tipo: TipoDeuda?

    init(nombre: String, saldo: Decimal, cuota: Decimal, tasa: Double, tipoTasa: TipoTasa = .ea,
         diaPago: Int, recordatorio: Bool = true, tipo: TipoDeuda?) {
        self.nombre = nombre
        self.saldo = saldo
        self.montoInicial = saldo
        self.cuota = cuota
        self.tasa = tasa
        self.tipoTasa = tipoTasa
        self.diaPago = diaPago
        self.recordatorio = recordatorio
        self.tipo = tipo
    }

    var tasaMensual: Double { Interes.tasaMensual(tasa, tipo: tipoTasa) }

    /// Entrada para `PlanDePago` y los demás cálculos en `Double`.
    var paraPlan: PlanDePago.Deuda {
        .init(nombre: nombre, saldo: saldo.double, tasaMensual: tasaMensual, cuota: cuota.double)
    }
}

@Model
final class TipoDeuda {
    @Attribute(.unique) var nombre: String
    var colorHex: String
    @Relationship(deleteRule: .nullify, inverse: \Deuda.tipo)
    var deudas: [Deuda] = []

    init(nombre: String, colorHex: String) {
        self.nombre = nombre
        self.colorHex = colorHex
    }

    // DEU-08, con los colores de NuevaDeuda.dc.html.
    static let predeterminados: [(nombre: String, color: String)] = [
        ("Tarjeta de crédito", "2F5BFF"), ("Compra a cuotas", "EA580C"), ("Libre inversión", "0D9488"),
        ("Crédito de vehículo", "7C3AED"), ("Crédito de vivienda", "0369A1"), ("Préstamo personal", "BE185D"),
        ("Otro", "64748B"),
    ]
}

nonisolated extension Decimal {
    var double: Double { NSDecimalNumber(decimal: self).doubleValue }
}
