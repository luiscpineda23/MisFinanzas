import Foundation
import SwiftData

@Model
final class Deuda {
    /// Identifica sus notificaciones pendientes.
    var uuid = UUID()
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
    /// Último "Registrar pago"; si cae en el periodo actual, la cuota no sale en Próximos pagos (INI-04).
    var ultimoPago: Date?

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

    var interesDelMes: Decimal { (saldo * Decimal(tasaMensual)).redondeado() }

    /// DEU-11: baja el saldo en el abono a capital del mes (cuota − interés); nunca por debajo de 0.
    func registrarPago(_ fecha: Date = .now) {
        saldo = max(0, saldo + interesDelMes - cuota)
        ultimoPago = fecha
    }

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

    /// A 2 decimales: los centavos de USD/EUR; en COP no cambia nada visible.
    func redondeado(_ escala: Int = 2) -> Decimal {
        var origen = self, r = Decimal()
        NSDecimalRound(&r, &origen, escala, .plain)
        return r
    }
}
