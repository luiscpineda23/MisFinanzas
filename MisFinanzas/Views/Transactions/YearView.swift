import Charts
import SwiftUI

/// Vista "Año" de Movimientos.dc.html (MOV-07).
struct YearView: View {
    let summary: TransactionSummary.YearSummary
    let currentPeriod: FinancialPeriod.Period
    let currency: String
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(spacing: 14) {
            savingsCard
            expensesByPeriod
            if !summary.categories.isEmpty { categories }
        }
    }

    private var savingsCard: some View {
        let savingsRate = DebtSummary.percentText(summary.income > 0 ? (summary.savings / summary.income).double : 0, decimals: 0, locale: locale)
        return VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(.yearSavingsPercent(savingsRate)).scaledFont(13, .medium)
                Text(summary.savings.currency(currency)).scaledFont(30, .heavy)
                    .lineLimit(1).minimumScaleFactor(0.6)
            }
            HStack(spacing: 10) {
                miniStat(.incomeUp, summary.income)
                miniStat(.expensesDown, summary.expenses)
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 18).padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.brand, in: RoundedRectangle(cornerRadius: 24))
        .shadow(color: Color.brand.opacity(0.45), radius: 20, y: 18)
    }

    private func miniStat(_ title: LocalizedStringResource, _ value: Decimal) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).scaledFont(12, .medium)
            Text(value.currency(currency)).scaledFont(15, .bold).lineLimit(1).minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 14))
    }

    private var expensesByPeriod: some View {
        // Etiqueta única por barra (ene…dic): las iniciales se repiten (M, J, A) y fusionarían barras.
        let bars = summary.periods.map { (month: DateText.shortMonthName(Calendar.current.component(.month, from: $0.period.start), locale: locale),
                                          expenses: $0.expenses.double, isCurrent: $0.period == currentPeriod) }
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(.expensesByPeriod).scaledFont(14, .bold)
                Spacer()
                Text(.averagePerMonth((summary.expenses / 12).currency(currency)))
                    .scaledFont(12, .medium).foregroundStyle(Color.textSecondary)
            }
            Chart(bars, id: \.month) { bar in
                BarMark(x: .value(.period, bar.month), y: .value(.expenses, bar.expenses))
                    .foregroundStyle(bar.isCurrent ? Color.brand.opacity(0.45) : Color.brand)
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: 6, bottomLeadingRadius: 3, bottomTrailingRadius: 3, topTrailingRadius: 6))
            }
            .chartYAxis(.hidden)
            .chartXAxis {
                AxisMarks { value in
                    AxisValueLabel {
                        Text((value.as(String.self) ?? "").prefix(1).uppercased()).scaledFont(10, .bold)
                    }
                }
            }
            .frame(height: 70)
            .accessibilityLabel(Text(.expensesByPeriodChart))
        }
        .card()
    }

    private var categories: some View {
        let maxValue = summary.categories.first?.total ?? 1
        return VStack(alignment: .leading, spacing: 0) {
            Text(.yearExpensesByCategory).scaledFont(14, .bold).padding(.vertical, 4)
            ForEach(summary.categories.indices, id: \.self) { index in
                let entry = summary.categories[index]
                VStack(spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(entry.category.translated(locale)).scaledFont(13, .semibold)
                        Spacer()
                        Text(DebtSummary.percentText((entry.total / summary.expenses).double, decimals: 0, locale: locale))
                            .scaledFont(12, .semibold).foregroundStyle(Color.textSecondary)
                        Text(entry.total.currency(currency)).scaledFont(13, .bold).frame(minWidth: 92, alignment: .trailing)
                    }
                    StackedBar(parts: [((entry.total / maxValue).double, categoryPalette[min(index, categoryPalette.count - 1)]),
                                       (1 - (entry.total / maxValue).double, Color.surfaceSoft)], height: 6)
                }
                .padding(.vertical, 5)
            }
        }
        .card(padding: 16)
    }
}
