import Foundation

nonisolated enum Estrategia: String, Codable, CaseIterable {
    /// Mayor tasa primero.
    case avalancha
    /// Menor saldo primero.
    case bolaDeNieve
}

/// Traducción de simulate() en BolaDeNieve.dc.html.
nonisolated enum PlanDePago {
    struct Deuda {
        var nombre: String
        var saldo: Double
        var tasaMensual: Double
        var cuota: Double
    }

    struct Resultado {
        /// Meses hasta quedar libre (tope 240).
        var meses: Int
        var intereses: Double
        /// En orden de prioridad; `mesFinal` 0 = no termina dentro del tope.
        var orden: [(nombre: String, mesFinal: Int)]
    }

    static let tope = 240

    /// Índices en orden de pago (DEU-02). `sorted` es estable, igual que Array.sort en JS.
    static func prioridad(_ deudas: [Deuda], _ estrategia: Estrategia) -> [Int] {
        deudas.indices.sorted {
            estrategia == .avalancha ? deudas[$0].tasaMensual > deudas[$1].tasaMensual : deudas[$0].saldo < deudas[$1].saldo
        }
    }

    static func simular(_ deudas: [Deuda], estrategia: Estrategia, extra: Double) -> Resultado {
        var saldos = deudas.map(\.saldo)
        var fin = Array(repeating: 0, count: deudas.count)
        let orden = prioridad(deudas, estrategia)
        let presupuesto = deudas.reduce(0) { $0 + $1.cuota } + extra
        var mes = 0
        var intereses = 0.0

        while saldos.contains(where: { $0 > 0.5 }) && mes < tope {
            mes += 1
            var disponible = presupuesto
            for i in deudas.indices where saldos[i] > 0 {
                let interes = saldos[i] * deudas[i].tasaMensual
                intereses += interes
                saldos[i] += interes
            }
            for i in deudas.indices where saldos[i] > 0 {
                let pago = min(deudas[i].cuota, saldos[i])
                saldos[i] -= pago
                disponible -= pago
            }
            for i in orden where saldos[i] > 0 && disponible > 0 {
                let pago = min(disponible, saldos[i])
                saldos[i] -= pago
                disponible -= pago
            }
            for i in deudas.indices where saldos[i] <= 0.5 && fin[i] == 0 {
                saldos[i] = 0
                fin[i] = mes
            }
        }
        return Resultado(meses: mes, intereses: intereses, orden: orden.map { (deudas[$0].nombre, fin[$0]) })
    }
}
