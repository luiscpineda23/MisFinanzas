import Foundation

/// Datos de Main.dc.html (INI-04).
enum HomeSummary {
    struct UpcomingPayment {
        var name: String
        var amount: Decimal
        var date: Date
        var isDebt: Bool
    }

    /// Gastos fijos y cuotas pendientes, por fecha. Lo ya marcado en el periodo actual no aparece.
    static func upcomingPayments(fixedItems: [FixedItem], debts: [Debt], period: FinancialPeriod.Period, today: Date = .now,
                                 calendar: Calendar = .current) -> [UpcomingPayment] {
        let fromFixedItems = fixedItems.filter { !$0.isIncome }.compactMap { item -> UpcomingPayment? in
            let date = item.frequency.nextDate(days: item.days, from: today, calendar: calendar)
            return item.isPaid(in: period) && period.contains(date, calendar: calendar) ? nil : UpcomingPayment(name: item.name, amount: item.amount, date: date, isDebt: false)
        }
        let fromDebts = debts.filter { $0.balance > 0 }.compactMap { debt -> UpcomingPayment? in
            let date = Frequency.monthly.nextDate(days: [debt.paymentDay], from: today, calendar: calendar)
            let alreadyPaid = debt.lastPaymentDate.map { period.contains($0, calendar: calendar) && period.contains(date, calendar: calendar) } ?? false
            return alreadyPaid ? nil : UpcomingPayment(name: debt.name, amount: min(debt.installment, debt.balance + debt.monthlyInterest), date: date, isDebt: true)
        }
        return (fromFixedItems + fromDebts).sorted { $0.date < $1.date }
    }
}
