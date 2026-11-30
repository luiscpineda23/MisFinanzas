import SwiftData
import SwiftUI

/// BolaDeNieve.dc.html (DEU-12).
struct PayoffPlanView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var debts: [Debt]
    @Query private var settings: [AppSettings]
    @AppStorage("strategy") private var strategy = Strategy.avalanche
    @State private var extra = 200_000.0
    @Environment(\.locale) private var locale

    private var currency: String { settings.first?.baseCurrency ?? "COP" }
    /// Como el diseño: montos del plan redondeados a centenas.
    private func money(_ value: Double) -> String { Decimal((value / 100).rounded() * 100).currency(currency) }

    var body: some View {
        let activeDebts = debts.filter { $0.balance > 0 }
        let planInput = activeDebts.map(\.planInput)
        let outcome = PayoffPlan.simulate(planInput, strategy: strategy, extra: extra)
        let otherStrategy = PayoffPlan.simulate(planInput, strategy: strategy == .avalanche ? .snowball : .avalanche, extra: extra)
        let withoutExtra = PayoffPlan.simulate(planInput, strategy: strategy, extra: 0)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    SquareButton(icon: "chevron.left", label: .back) { dismiss() }
                    Text(.paymentPlan).scaledFont(24, .heavy)
                }
                SegmentedPicker(options: [(.avalanche, .strategyAvalanche), (.snowball, .strategySnowball)], selection: $strategy)

                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(.extraMonthlyPayment).scaledFont(14, .bold)
                        Spacer()
                        Text(money(extra)).scaledFont(17, .heavy).foregroundStyle(Color.brandText)
                            .contentTransition(.numericText())
                    }
                    Slider(value: $extra.animation(.snappy), in: 0...500_000, step: 50_000)
                        .tint(Color.brand)
                        .accessibilityLabel(Text(.extraMonthlyPayment))
                        .accessibilityValue(money(extra))
                    HStack {
                        Text(money(0))
                        Spacer()
                        Text(money(500_000))
                    }
                    .scaledFont(11, .semibold).foregroundStyle(Color.textSecondary)
                }
                .card(padding: 16)

                if activeDebts.isEmpty {
                    Text(.noDebtsLeft).scaledFont(15, .semibold)
                        .frame(maxWidth: .infinity).padding(.top, 24)
                } else {
                    outcomeCard(outcome, otherStrategy: otherStrategy, withoutExtra: withoutExtra)
                    paymentOrderCard(outcome, activeDebts: activeDebts)
                }
            }
            .foregroundStyle(Color.text)
            .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 24)
        }
        .background(Color.appBackground)
        .toolbar(.hidden, for: .navigationBar)
    }

    private func outcomeCard(_ outcome: PayoffPlan.Outcome, otherStrategy: PayoffPlan.Outcome, withoutExtra: PayoffPlan.Outcome) -> some View {
        let hitsLimit = outcome.months >= PayoffPlan.monthLimit
        let difference = otherStrategy.totalInterest - outcome.totalInterest
        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(.debtFreeIn).scaledFont(13, .medium)
                Text(hitsLimit ? String(.over20Years, locale: locale) : DebtsView.monthsText(outcome.months, locale)).scaledFont(32, .heavy)
                    .contentTransition(.numericText())
                Text(hitsLimit ? .planNeverEnds
                          : .finishInDate(DebtSummary.monthLabel(outcome.months, from: .now, locale: locale)))
                    .scaledFont(14, .semibold)
            }
            HStack(spacing: 10) {
                miniStat(.totalInterest, money(outcome.totalInterest))
                // Con abono: cuánto ahorra frente a no abonar; sin abono: frente a la otra estrategia.
                if extra > 0 {
                    miniStat(.savedByExtraPayment, money(withoutExtra.totalInterest - outcome.totalInterest))
                } else {
                    miniStat(strategy == .avalanche ? .vsSnowball : .vsAvalanche,
                             difference >= 0 ? String(.amountLess(money(difference)), locale: locale) : String(.amountMore(money(-difference)), locale: locale))
                }
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20).padding(.vertical, 18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.brand, in: RoundedRectangle(cornerRadius: 24))
        .shadow(color: Color.brand.opacity(0.45), radius: 20, y: 18)
    }

    private func miniStat(_ title: LocalizedStringResource, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).scaledFont(12, .medium).lineLimit(1).minimumScaleFactor(0.8)
            Text(value).scaledFont(15, .bold).lineLimit(1).minimumScaleFactor(0.7).contentTransition(.numericText())
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 14))
    }

    private func paymentOrderCard(_ outcome: PayoffPlan.Outcome, activeDebts: [Debt]) -> some View {
        let order = PayoffPlan.priorityOrder(activeDebts.map(\.planInput), strategy)
        return VStack(alignment: .leading, spacing: 8) {
            Text(.paymentOrder).scaledFont(17, .bold)
            VStack(spacing: 0) {
                ForEach(Array(order.enumerated()), id: \.element) { position, debtIndex in
                    let debt = activeDebts[debtIndex]
                    let payoffMonth = outcome.order[position].payoffMonth
                    let isLast = position == order.count - 1
                    HStack(alignment: .top, spacing: 14) {
                        VStack(spacing: 4) {
                            Text(verbatim: "\(position + 1)").scaledFont(13, .heavy).foregroundStyle(Color.brandText)
                                .frame(width: 28, height: 28).background(Color.brandSoft, in: Circle())
                            Rectangle().fill(isLast ? .clear : Color.brandSoft).frame(width: 2)
                        }
                        .padding(.top, 12)
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(debt.name).scaledFont(14, .bold)
                                Text(.planDebtSummary(money(debt.installment.double), DebtSummary.percentText(debt.rate, locale: locale), debt.rateType.rawValue.uppercased()))
                                    .scaledFont(12).foregroundStyle(Color.textSecondary)
                            }
                            .lineLimit(1)
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(.paidOffIn).scaledFont(12).foregroundStyle(Color.textSecondary)
                                Text(payoffMonth > 0 ? DebtSummary.monthLabel(payoffMonth, from: .now, locale: locale) : "—").scaledFont(14, .heavy)
                                    .foregroundStyle(Color.income).contentTransition(.numericText())
                            }
                        }
                        .padding(.vertical, 12)
                        .overlay(alignment: .bottom) { if !isLast { Divider().overlay(Color.surfaceSoft) } }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 6)
            .background(Color.surface, in: RoundedRectangle(cornerRadius: 22))
            .animation(.motion(.spring(response: 0.45, dampingFraction: 0.8)), value: strategy)
            Text(.planDisclaimer)
                .scaledFont(11).foregroundStyle(Color.textSecondary).padding(.horizontal, 4)
        }
    }
}
