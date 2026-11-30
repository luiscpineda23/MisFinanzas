import SwiftData
import SwiftUI

enum DebtRoute: Hashable {
    case detail(Debt)
    case plan
}

/// Deudas.dc.html (DEU-01 a DEU-03, DEU-13).
struct DebtsView: View {
    @Query private var debts: [Debt]
    @Query private var settings: [AppSettings]
    @AppStorage("strategy") private var strategy = Strategy.avalanche
    @State private var navigationPath = NavigationPath()
    @State private var isAddingDebt = false
    @Environment(\.locale) private var locale

    private var currency: String { settings.first?.baseCurrency ?? "COP" }

    var body: some View {
        NavigationStack(path: $navigationPath) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text(.debts).scaledFont(26, .heavy)
                        Spacer()
                        SquareButton(icon: "plus", label: .addDebt) { isAddingDebt = true }
                    }
                    if debts.isEmpty {
                        Text(.noDebts)
                            .scaledFont(14, .medium).foregroundStyle(Color.textSecondary)
                            .frame(maxWidth: .infinity).padding(.top, 40).multilineTextAlignment(.center)
                    } else {
                        summaryCard.entrance(1)
                        strategyPicker.entrance(2)
                        debtList.entrance(3)
                    }
                }
                .foregroundStyle(Color.text)
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 24)
            }
            .background(Color.appBackground)
            .tabBarInset()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: DebtRoute.self) { route in
                Group {
                    switch route {
                    case .detail(let debt): DebtDetailView(debt: debt) { navigationPath.append(DebtRoute.plan) }
                    case .plan: PayoffPlanView()
                    }
                }
                .tabBarInset()
            }
        }
        .sheet(isPresented: $isAddingDebt) { DebtFormView() }
    }

    private var activeDebts: [Debt] { debts.filter { $0.balance > 0 } }

    /// DEU-01 y DEU-13.
    private var summaryCard: some View {
        let sum = { (value: (Debt) -> Decimal) in activeDebts.reduce(Decimal(0)) { $0 + value($1) } }
        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(.interestYouPayThisMonth).scaledFont(13, .medium).foregroundStyle(Color(hex: "CBD5E1"))
                Text(sum(\.monthlyInterest).currency(currency)).scaledFont(34, .heavy).foregroundStyle(Color(hex: "FDBA74"))
                    .lineLimit(1).minimumScaleFactor(0.6).contentTransition(.numericText())
            }
            HStack {
                darkStat(.totalOwed, sum(\.balance))
                darkStat(.monthPayments, sum(\.installment))
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20).padding(.vertical, 18)
        .frame(maxWidth: .infinity, alignment: .leading)
        // Oscura en los dos modos; en oscuro se separa del fondo con un borde.
        .background(Color(hex: "0F172A"), in: RoundedRectangle(cornerRadius: 26))
        .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(Color.surfaceSoft.opacity(0.6)))
    }

    private func darkStat(_ title: LocalizedStringResource, _ value: Decimal) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).scaledFont(12).foregroundStyle(Color(hex: "CBD5E1"))
            Text(value.currency(currency)).scaledFont(16, .bold).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// DEU-02.
    private var strategyPicker: some View {
        VStack(spacing: 8) {
            SegmentedPicker(options: [(.avalanche, .strategyAvalanche), (.snowball, .strategySnowball)], selection: $strategy)
            HStack(alignment: .top, spacing: 10) {
                Text(strategy == .avalanche ? .avalancheDescription
                                              : .snowballDescription)
                    .scaledFont(12, .medium).foregroundStyle(Color.textSecondary)
                Spacer()
                Button(.seePlan) { navigationPath.append(DebtRoute.plan) }
                    .scaledFont(12, .bold).foregroundStyle(Color.brandText)
            }
            .padding(.horizontal, 4)
        }
    }

    private var debtList: some View {
        let order = PayoffPlan.priorityOrder(activeDebts.map(\.planInput), strategy).map { activeDebts[$0] }
        let paidOffDebts = debts.filter { $0.balance <= 0 }
        return VStack(spacing: 10) {
            ForEach(order) { debt in
                debtCard(debt, isFirst: debt.id == order.first?.id)
            }
            ForEach(paidOffDebts) { debtCard($0, isFirst: false) }
        }
        .animation(.motion(.spring(response: 0.45, dampingFraction: 0.8)), value: strategy)
    }

    /// DEU-03.
    private func debtCard(_ debt: Debt, isFirst: Bool) -> some View {
        let months = Interest.remainingMonths(balance: debt.balance.double, installment: debt.installment.double, monthlyRate: debt.monthlyRate)
        return NavigationLink(value: DebtRoute.detail(debt)) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(debt.name).scaledFont(15, .bold)
                        Text(debt.debtType?.name.translated(locale) ?? String(.noType, locale: locale)).scaledFont(11, .semibold).foregroundStyle(Color.textSecondary)
                    }
                    .lineLimit(1)
                    if isFirst {
                        Text(.payFirstBadge).scaledFont(10, .heavy).foregroundStyle(Color.brandText)
                            .padding(.horizontal, 7).padding(.vertical, 3)
                            .background(Color.brandSoft, in: Capsule())
                            .fixedSize()
                    }
                    Spacer()
                    Text(debt.balance.currency(currency)).scaledFont(15, .heavy).lineLimit(1).minimumScaleFactor(0.7)
                }
                if debt.balance > 0 {
                    HStack(alignment: .top, spacing: 8) {
                        stat(.rate, "\(DebtSummary.percentText(debt.rate, locale: locale)) \(debt.rateType.rawValue.uppercased())",
                             String(.monthlyRateShort(DebtSummary.percentText(debt.monthlyRate, decimals: 2, locale: locale)), locale: locale))
                        stat(.monthInterest, debt.monthlyInterest.currency(currency), String(.ofAmount(debt.installment.currency(currency)), locale: locale), color: .expense)
                        stat(.finishIn, months.map { Self.monthsText($0, locale) } ?? String(.paymentTooLow, locale: locale), "",
                             color: months == nil ? .expense : .text)
                    }
                } else {
                    Text(.paidOffBadge).scaledFont(13, .bold).foregroundStyle(Color.income)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
            .background(Color.surface, in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(isFirst ? Color.brand : .clear, lineWidth: 2))
        }
        .buttonStyle(PressStyle())
    }

    /// "1 mes" / "N meses".
    static func monthsText(_ count: Int, _ locale: Locale) -> String {
        count == 1 ? String(.oneMonth, locale: locale) : String(.nMonths(count), locale: locale)
    }

    private func stat(_ title: LocalizedStringResource, _ value: String, _ subtitle: String, color: Color = .text) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title).scaledFont(11).foregroundStyle(Color.textSecondary)
            Text(value).scaledFont(13, .bold).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.7)
            if !subtitle.isEmpty { Text(subtitle).scaledFont(11).foregroundStyle(Color.textSecondary).lineLimit(1).minimumScaleFactor(0.8) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Botón blanco de 44 pt con ícono (agregar, volver, editar).
struct SquareButton: View {
    let icon: String
    let label: LocalizedStringResource
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon).scaledFont(18, .bold)
                .frame(width: 44, height: 44)
                .background(Color.surface, in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(Text(label))
    }
}

#Preview {
    DebtsView().modelContainer(SeedData.inMemoryContainer())
}
