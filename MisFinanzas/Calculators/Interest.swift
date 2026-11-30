import Foundation

nonisolated enum RateType: String, Codable, CaseIterable {
    case ea, mv
}

/// Fórmulas de la vista previa de NuevaDeuda.dc.html. Tasas en fracción (0,285 = 28,5 %).
nonisolated enum Interest {
    /// EA → mensual equivalente. MV ya es mensual y se usa directa.
    static func monthlyRate(_ rate: Double, rateType: RateType) -> Double {
        switch rateType {
        case .ea: pow(1 + rate, 1.0 / 12.0) - 1
        case .mv: rate
        }
    }

    static func monthlyInterest(balance: Double, monthlyRate: Double) -> Double {
        balance * monthlyRate
    }

    /// Cuotas que faltan con cuota fija; `nil` si la cuota no cubre el interés del mes.
    static func remainingMonths(balance: Double, installment: Double, monthlyRate: Double) -> Int? {
        guard balance > 0 else { return 0 }
        guard installment > balance * monthlyRate else { return nil }
        if monthlyRate == 0 { return Int((balance / installment).rounded(.up)) }
        return Int((-log(1 - monthlyRate * balance / installment) / log(1 + monthlyRate)).rounded(.up))
    }

    /// Saldo después de pagar una cuota: se causa el interés y se descuenta la cuota (DEU-11).
    static func balanceAfterPayment(balance: Double, installment: Double, monthlyRate: Double) -> Double {
        max(0, balance * (1 + monthlyRate) - installment)
    }
}
