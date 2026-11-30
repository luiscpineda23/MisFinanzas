import SwiftData
import SwiftUI

/// DetalleDeuda.dc.html (DEU-10, DEU-11).
struct DebtDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var settings: [AppSettings]
    let debt: Debt
    let onSimulate: () -> Void
    @State private var isEditing = false
    @State private var isConfirmingPayment = false
    @Environment(\.locale) private var locale

    private let calendar = Calendar.current
    private var currency: String { settings.first?.baseCurrency ?? "COP" }

    var body: some View {
        // Tras borrarla desde Editar, la vista sigue viva un instante mientras vuelve a la lista.
        if debt.isDeleted || debt.modelContext == nil {
            Color.appBackground.toolbar(.hidden, for: .navigationBar)
        } else {
            content
        }
    }

    @ViewBuilder
    private var content: some View {
        let monthlyRate = debt.monthlyRate
        let months = Interest.remainingMonths(balance: debt.balance.double, installment: debt.installment.double, monthlyRate: monthlyRate)
        let nextDue = Frequency.monthly.nextDate(days: [debt.paymentDay], from: .now, calendar: calendar)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    SquareButton(icon: "chevron.left", label: .back) { dismiss() }
                    VStack(alignment: .leading, spacing: 0) {
                        Text(debt.name).scaledFont(21, .heavy)
                        Text(debt.debtType?.name.translated(locale) ?? String(.noType, locale: locale)).scaledFont(12, .semibold).foregroundStyle(Color.textSecondary)
                    }
                    .lineLimit(1)
                    Spacer()
                    SquareButton(icon: "pencil", label: .editDebt) { isEditing = true }
                }

                balanceCard

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                    cell(.rate, "\(DebtSummary.percentText(debt.rate, locale: locale)) \(debt.rateType.rawValue.uppercased())",
                         String(.monthlyRate(DebtSummary.percentText(monthlyRate, decimals: 2, locale: locale)), locale: locale))
                    cell(.payment, debt.installment.currency(currency), String(.dayNOfEachMonth(debt.paymentDay), locale: locale))
                    cell(.nextPayment, DateText.shortDate(nextDue, locale: locale, calendar: calendar),
                         FixedItemSummary.relativeDay(nextDue, today: .now, locale: locale, calendar: calendar), subtitleColor: .expense)
                    cell(.finish, months.map { DebtSummary.monthLabel($0, from: .now, locale: locale) } ?? "—",
                         months.map { $0 == 1 ? String(.onePayment, locale: locale) : String(.nPayments($0), locale: locale) }
                              ?? String(.paymentTooLow, locale: locale))
                }

                if debt.balance > 0 {
                    paymentSplit
                    projection
                }

                HStack(spacing: 10) {
                    Button(action: onSimulate) {
                        Text(.simulateExtraPayment).frame(maxWidth: .infinity, minHeight: 52)
                            .foregroundStyle(.white).background(Color.brand, in: RoundedRectangle(cornerRadius: 16))
                    }
                    Button { isConfirmingPayment = true } label: {
                        Text(.recordPayment).frame(maxWidth: .infinity, minHeight: 52)
                            .foregroundStyle(Color.brandText).background(Color.brandSoft, in: RoundedRectangle(cornerRadius: 16))
                    }
                    .disabled(debt.balance <= 0)
                    .confirmationDialog(.recordPaymentOf(debt.installment.currency(currency)), isPresented: $isConfirmingPayment, titleVisibility: .visible) {
                        Button(.recordPayment) {
                            withAnimation(.smooth) { debt.recordPayment() }
                            try? modelContext.save()
                            Task { await ReminderScheduler.sync(modelContext) }
                        }
                    } message: {
                        let newBalance = Decimal(Interest.balanceAfterPayment(balance: debt.balance.double, installment: debt.installment.double, monthlyRate: monthlyRate))
                        Text(.balanceGoesFromTo(debt.balance.currency(currency), newBalance.currency(currency)))
                    }
                }
                .scaledFont(15, .heavy)
                .buttonStyle(PressStyle())
            }
            .foregroundStyle(Color.text)
            .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 24)
        }
        .background(Color.appBackground)
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $isEditing) { DebtFormView(debt: debt) { dismiss() } }
    }

    private var balanceCard: some View {
        let paidFraction = debt.initialBalance > 0 ? max(0, 1 - (debt.balance / debt.initialBalance).double) : 0
        return VStack(alignment: .leading, spacing: 10) {
            Text(.currentBalance).scaledFont(13, .medium).foregroundStyle(Color.textSecondary)
            Text(debt.balance.currency(currency)).scaledFont(32, .heavy).padding(.top, -6)
                .lineLimit(1).minimumScaleFactor(0.6).contentTransition(.numericText())
            StackedBar(parts: [(paidFraction, Color.success), (1 - paidFraction, Color.surfaceSoft)])
            HStack {
                Text(.paidSoFar(DebtSummary.percentText(paidFraction, decimals: 0, locale: locale))).foregroundStyle(Color.income)
                Spacer()
                Text(.ofAmount(debt.initialBalance.currency(currency))).foregroundStyle(Color.textSecondary)
            }
            .scaledFont(12, .semibold)
        }
        .card(cornerRadius: 24, padding: 18)
    }

    private func cell(_ title: LocalizedStringResource, _ value: String, _ subtitle: String, subtitleColor: Color = .textSecondary) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).scaledFont(12).foregroundStyle(Color.textSecondary)
            Text(value).scaledFont(16, .heavy).lineLimit(1).minimumScaleFactor(0.7)
            Text(subtitle).scaledFont(12, subtitleColor == .textSecondary ? .regular : .semibold).foregroundStyle(subtitleColor)
                .lineLimit(1).minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 18))
    }

    /// "Así se reparte tu próxima cuota".
    private var paymentSplit: some View {
        let interest = debt.monthlyInterest
        // La última cuota puede ser menor que la pactada.
        let payment = min(debt.installment, debt.balance + interest)
        let capital = max(0, payment - interest)
        let principalFraction = payment > 0 ? (capital / payment).double : 0
        return VStack(alignment: .leading, spacing: 10) {
            Text(.nextPaymentSplit).scaledFont(14, .bold)
            StackedBar(parts: [(principalFraction, Color.brand), (1 - principalFraction, Color.expenseBar)], height: 12)
            HStack {
                Text(.principalAmountPercent(capital.currency(currency), DebtSummary.percentText(principalFraction, decimals: 0, locale: locale))).foregroundStyle(Color.brandText)
                Spacer()
                Text(.interestAmountPercent(min(interest, payment).currency(currency), DebtSummary.percentText(1 - principalFraction, decimals: 0, locale: locale))).foregroundStyle(Color.expense)
            }
            .scaledFont(12, .semibold).lineLimit(1).minimumScaleFactor(0.8)
        }
        .card(cornerRadius: 22, padding: 16)
    }

    /// "Saldo proyectado": 6 barras hasta 0.
    @ViewBuilder
    private var projection: some View {
        let chartPoints = DebtSummary.chartPoints(balance: debt.balance.double, installment: debt.installment.double, monthlyRate: debt.monthlyRate)
        if let maxValue = chartPoints.first?.balance, maxValue > 0 {
            VStack(alignment: .leading, spacing: 12) {
                Text(.projectedBalance).scaledFont(14, .bold)
                HStack(alignment: .bottom, spacing: 10) {
                    ForEach(chartPoints.indices, id: \.self) { index in
                        let point = chartPoints[index]
                        let isLast = index == chartPoints.count - 1
                        VStack(spacing: 8) {
                            UnevenRoundedRectangle(topLeadingRadius: isLast ? 2 : 10, bottomLeadingRadius: isLast ? 2 : 4,
                                                   bottomTrailingRadius: isLast ? 2 : 4, topTrailingRadius: isLast ? 2 : 10)
                                .fill(isLast ? Color.success : Color.brand.opacity(1 - Double(index) * 0.14))
                                .frame(height: isLast ? 4 : max(4, 110 * point.balance / maxValue))
                                .frame(height: 110, alignment: .bottom)
                            Text(index == 0 ? String(.today, locale: locale) : DebtSummary.monthLabel(point.month, from: .now, abbreviated: true, locale: locale, calendar: calendar))
                                .scaledFont(11, .semibold)
                                .foregroundStyle(isLast ? Color.income : Color.textSecondary)
                                .lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .frame(maxWidth: .infinity)
                        .accessibilityElement(children: .combine)
                        .accessibilityValue(Decimal(point.balance).currency(currency))
                    }
                }
            }
            .card(cornerRadius: 22, padding: 16)
        }
    }
}
