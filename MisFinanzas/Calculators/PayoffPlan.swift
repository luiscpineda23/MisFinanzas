import Foundation

nonisolated enum Strategy: String, Codable, CaseIterable {
    /// Mayor tasa primero.
    case avalanche
    /// Menor saldo primero.
    case snowball
}

/// Traducción de simulate() en BolaDeNieve.dc.html.
nonisolated enum PayoffPlan {
    struct Debt {
        var name: String
        var balance: Double
        var monthlyRate: Double
        var installment: Double
    }

    struct Outcome {
        /// Meses hasta quedar libre (tope 240).
        var months: Int
        var totalInterest: Double
        /// En orden de prioridad; `payoffMonth` 0 = no termina dentro del tope.
        var order: [(name: String, payoffMonth: Int)]
    }

    static let monthLimit = 240

    /// Índices en orden de pago (DEU-02). `sorted` es estable, igual que Array.sort en JS.
    static func priorityOrder(_ debts: [Debt], _ strategy: Strategy) -> [Int] {
        debts.indices.sorted {
            strategy == .avalanche ? debts[$0].monthlyRate > debts[$1].monthlyRate : debts[$0].balance < debts[$1].balance
        }
    }

    static func simulate(_ debts: [Debt], strategy: Strategy, extra: Double) -> Outcome {
        var balances = debts.map(\.balance)
        var payoffMonth = Array(repeating: 0, count: debts.count)
        let order = priorityOrder(debts, strategy)
        let budget = debts.reduce(0) { $0 + $1.installment } + extra
        var month = 0
        var totalInterest = 0.0

        while balances.contains(where: { $0 > 0.5 }) && month < monthLimit {
            month += 1
            var available = budget
            for index in debts.indices where balances[index] > 0 {
                let interest = balances[index] * debts[index].monthlyRate
                totalInterest += interest
                balances[index] += interest
            }
            for index in debts.indices where balances[index] > 0 {
                let payment = min(debts[index].installment, balances[index])
                balances[index] -= payment
                available -= payment
            }
            for index in order where balances[index] > 0 && available > 0 {
                let payment = min(available, balances[index])
                balances[index] -= payment
                available -= payment
            }
            for index in debts.indices where balances[index] <= 0.5 && payoffMonth[index] == 0 {
                balances[index] = 0
                payoffMonth[index] = month
            }
        }
        return Outcome(months: month, totalInterest: totalInterest, order: order.map { (debts[$0].name, payoffMonth[$0]) })
    }
}
