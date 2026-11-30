import Foundation
import SwiftData

@Model
final class FixedItem {
    /// Identifica sus notificaciones pendientes.
    var uuid = UUID()
    var name: String
    /// Monto por pago (no mensualizado).
    var amount: Decimal
    var isIncome: Bool
    var frequency: Frequency
    /// Ver `Frequency.nextDate(days:)`: mensual [día] · quincenal [d1, d2] · semanal [1–7] · anual [día, mes].
    var days: [Int]
    var reminderEnabled: Bool
    /// 1 a 10 (FIJ-09).
    var daysBefore: Int
    @Relationship(deleteRule: .cascade, inverse: \FixedPayment.fixedItem)
    var payments: [FixedPayment] = []

    init(name: String, amount: Decimal, isIncome: Bool, frequency: Frequency = .monthly, days: [Int],
         reminderEnabled: Bool = true, daysBefore: Int = 3) {
        self.name = name
        self.amount = amount
        self.isIncome = isIncome
        self.frequency = frequency
        self.days = days
        self.reminderEnabled = reminderEnabled
        self.daysBefore = daysBefore
    }

    /// Lo que pesa en un mes: monto × pagos al año / 12.
    var monthly: Decimal { amount * Decimal(frequency.paymentsPerYear) / 12 }

    func isPaid(in period: FinancialPeriod.Period) -> Bool { payments.contains { $0.periodStart == period.start } }
}

/// Marca de pagado/recibido de un fijo en un periodo financiero (FIJ-05).
@Model
final class FixedPayment {
    var periodStart: Date
    var fixedItem: FixedItem?

    init(periodStart: Date, fixedItem: FixedItem) {
        self.periodStart = periodStart
        self.fixedItem = fixedItem
    }
}
