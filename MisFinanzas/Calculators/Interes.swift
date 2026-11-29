import Foundation

nonisolated enum TipoTasa: String, Codable, CaseIterable {
    case ea, mv
}

/// Fórmulas de la vista previa de NuevaDeuda.dc.html. Tasas en fracción (0,285 = 28,5 %).
nonisolated enum Interes {
    /// EA → mensual equivalente. MV ya es mensual y se usa directa.
    static func tasaMensual(_ tasa: Double, tipo: TipoTasa) -> Double {
        switch tipo {
        case .ea: pow(1 + tasa, 1.0 / 12.0) - 1
        case .mv: tasa
        }
    }

    static func interesDelMes(saldo: Double, tasaMensual: Double) -> Double {
        saldo * tasaMensual
    }

    /// Cuotas que faltan con cuota fija; `nil` si la cuota no cubre el interés del mes.
    static func mesesRestantes(saldo: Double, cuota: Double, tasaMensual r: Double) -> Int? {
        guard saldo > 0 else { return 0 }
        guard cuota > saldo * r else { return nil }
        if r == 0 { return Int((saldo / cuota).rounded(.up)) }
        return Int((-log(1 - r * saldo / cuota) / log(1 + r)).rounded(.up))
    }

    /// Saldo después de pagar una cuota: se causa el interés y se descuenta la cuota (DEU-11).
    static func saldoTrasPago(saldo: Double, cuota: Double, tasaMensual r: Double) -> Double {
        max(0, saldo * (1 + r) - cuota)
    }
}
