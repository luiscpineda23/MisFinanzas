import Foundation
import SwiftData

@Model
final class Debt {
    /// Identifica sus notificaciones pendientes.
    var uuid = UUID()
    var name: String
    var balance: Decimal
    /// Saldo al registrarla; base del "% pagado" (DEU-10).
    var initialBalance: Decimal
    var installment: Decimal
    /// Fracción (0,172 = 17,2 %).
    var rate: Double
    var rateType: RateType
    var paymentDay: Int
    var reminderEnabled: Bool
    var debtType: DebtType?
    /// Último "Registrar pago"; si cae en el periodo actual, la cuota no sale en Próximos pagos (INI-04).
    var lastPaymentDate: Date?

    init(name: String, balance: Decimal, installment: Decimal, rate: Double, rateType: RateType = .ea,
         paymentDay: Int, reminderEnabled: Bool = true, debtType: DebtType?) {
        self.name = name
        self.balance = balance
        self.initialBalance = balance
        self.installment = installment
        self.rate = rate
        self.rateType = rateType
        self.paymentDay = paymentDay
        self.reminderEnabled = reminderEnabled
        self.debtType = debtType
    }

    var monthlyRate: Double { Interest.monthlyRate(rate, rateType: rateType) }

    var monthlyInterest: Decimal { (balance * Decimal(monthlyRate)).roundedTo() }

    /// DEU-11: baja el saldo en el abono a capital del mes (cuota − interés); nunca por debajo de 0.
    func recordPayment(_ date: Date = .now) {
        balance = max(0, balance + monthlyInterest - installment)
        lastPaymentDate = date
    }

    /// Entrada para `PayoffPlan` y los demás cálculos en `Double`.
    var planInput: PayoffPlan.Debt {
        .init(name: name, balance: balance.double, monthlyRate: monthlyRate, installment: installment.double)
    }
}

@Model
final class DebtType {
    @Attribute(.unique) var name: String
    var colorHex: String
    @Relationship(deleteRule: .nullify, inverse: \Debt.debtType)
    var debts: [Debt] = []

    init(name: String, colorHex: String) {
        self.name = name
        self.colorHex = colorHex
    }

    // DEU-08, con los colores de NuevaDeuda.dc.html.
    static let defaults: [(name: String, color: String)] = [
        ("Tarjeta de crédito", "2F5BFF"), ("Compra a cuotas", "EA580C"), ("Libre inversión", "0D9488"),
        ("Crédito de vehículo", "7C3AED"), ("Crédito de vivienda", "0369A1"), ("Préstamo personal", "BE185D"),
        ("Otro", "64748B"),
    ]
}

nonisolated extension Decimal {
    var double: Double { NSDecimalNumber(decimal: self).doubleValue }

    /// A 2 decimales: los centavos de USD/EUR; en COP no cambia nada visible.
    func roundedTo(_ scale: Int = 2) -> Decimal {
        var source = self, result = Decimal()
        NSDecimalRound(&result, &source, scale, .plain)
        return result
    }
}
