import Foundation
import SwiftData

@Model
final class Transaction {
    /// Siempre positivo; el signo lo da `isIncome`.
    var amount: Decimal
    var isIncome: Bool
    var category: String
    var date: Date
    var note: String
    /// Si se registró en otra moneda: el monto como se ingresó, su moneda y cuánto valía 1 en la base (MON-02).
    /// `amount` ya está convertido, así que los totales no cambian cuando cambian las tasas.
    var originalAmount: Decimal?
    var originalCurrency: String?
    var rateUsed: Decimal?

    init(amount: Decimal, isIncome: Bool, category: String, date: Date = .now, note: String = "") {
        self.amount = amount
        self.isIncome = isIncome
        self.category = category
        self.date = date
        self.note = note
    }

    /// Positivo para ingresos, negativo para gastos.
    var signedAmount: Decimal { isIncome ? amount : -amount }

    // MOV-02, en el orden de NuevoMovimiento.dc.html.
    static let expenseCategories = ["Comida", "Transporte", "Vivienda", "Salud", "Ocio", "Educación", "Servicios", "Otros"]
    static let incomeCategories = ["Salario", "Freelance", "Ventas", "Intereses", "Regalo", "Reembolso", "Arriendo", "Otros"]
}
