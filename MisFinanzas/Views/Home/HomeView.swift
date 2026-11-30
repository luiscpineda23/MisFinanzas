import SwiftData
import SwiftUI

/// Main.dc.html (INI-01 a INI-06).
struct HomeView: View {
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Query private var fixedItems: [FixedItem]
    @Query private var debts: [Debt]
    @Query private var settings: [AppSettings]
    /// Cambia de pestaña (Ver todos, intereses).
    let goTo: (AppTab) -> Void
    /// nil = el mes financiero actual.
    @State private var chosenSelection: PeriodSelection?
    @State private var isPeriodPickerOpen = false
    @State private var showsSettings = false
    @Environment(\.locale) private var locale

    private let calendar = Calendar.current
    private var appSettings: AppSettings? { settings.first }
    private var startDay: Int { appSettings?.startDay ?? 1 }
    private var usePreviousBusinessDay: Bool { appSettings?.usePreviousBusinessDay ?? false }
    private var currency: String { appSettings?.baseCurrency ?? "COP" }
    private var currentPeriod: FinancialPeriod.Period {
        FinancialPeriod.period(of: .now, startDay: startDay, usePreviousBusinessDay: usePreviousBusinessDay, calendar: calendar)
    }
    private var activeSelection: PeriodSelection { chosenSelection ?? .period(currentPeriod.start) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header.entrance(0)
                    balance.entrance(1)
                    upcomingPaymentsSection.entrance(2)
                    if debts.contains(where: { $0.balance > 0 }) { interestCard.entrance(3) }
                    if let latest = transactions.first {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(.recentTransactions).scaledFont(17, .bold)
                            TransactionRow(transaction: latest, currency: currency, showsDate: true)
                                .padding(.horizontal, 14).padding(.vertical, 2)
                                .background(Color.surface, in: RoundedRectangle(cornerRadius: 20))
                                .onTapGesture { goTo(.transactions) }
                        }
                        .entrance(4)
                    }
                }
                .foregroundStyle(Color.text)
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 24)
            }
            .background(Color.appBackground)
            .tabBarInset()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $showsSettings) { SettingsView().tabBarInset() }
        }
        .sheet(isPresented: $isPeriodPickerOpen) {
            PeriodPickerView(periodOptions: TransactionSummary.periodOptions(transactions, startDay: startDay, usePreviousBusinessDay: usePreviousBusinessDay, calendar: calendar),
                             yearOptions: TransactionSummary.yearOptions(transactions, startDay: startDay, usePreviousBusinessDay: usePreviousBusinessDay, calendar: calendar),
                                currentPeriod: currentPeriod, selection: activeSelection, startDay: startDay, currency: currency) { chosenSelection = $0 }
        }
    }

    /// INI-01 e INI-02.
    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(appSettings?.name.isEmpty == false ? .hiUser(appSettings!.name) : .hi)
                    .scaledFont(14).foregroundStyle(Color.textSecondary)
                Button { isPeriodPickerOpen = true } label: {
                    HStack(spacing: 6) {
                        Text(title).scaledFont(22, .heavy)
                        Image(systemName: "chevron.down").scaledFont(14, .bold)
                    }
                }
                .buttonStyle(PressStyle())
                .accessibilityHint(Text(.choosePeriod))
            }
            Spacer()
            Button { showsSettings = true } label: {
                Text(appSettings?.initials ?? "?").scaledFont(15, .bold).foregroundStyle(Color.brandText)
                    .frame(width: 44, height: 44)
                    .background(Color.brandSoft, in: Circle())
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel(Text(.profileAndSettings))
        }
    }

    private var title: String {
        switch activeSelection {
        case .year(let year): String(.yearN(String(year)), locale: locale)
        case .period(let start):
            DateText.periodRange(FinancialPeriod.period(of: start, startDay: startDay, usePreviousBusinessDay: usePreviousBusinessDay, calendar: calendar), locale: locale, calendar: calendar)
        }
    }

    /// INI-03.
    private var balance: some View {
        let totals: (income: Decimal, expenses: Decimal)
        switch activeSelection {
        case .year(let year):
            let yearSummary = TransactionSummary.yearSummary(transactions, year: year, startDay: startDay, usePreviousBusinessDay: usePreviousBusinessDay, calendar: calendar)
            totals = (yearSummary.income, yearSummary.expenses)
        case .period(let start):
            let period = FinancialPeriod.period(of: start, startDay: startDay, usePreviousBusinessDay: usePreviousBusinessDay, calendar: calendar)
            totals = TransactionSummary.totals(TransactionSummary.filtered(transactions, in: period, filter: .all, searchText: "", locale: locale, calendar: calendar))
        }
        let netBalance = totals.income - totals.expenses
        let isYear = if case .year = activeSelection { true } else { false }
        return VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(isYear ? .yearBalance : .periodBalance)
                    .scaledFont(14, .medium)
                Text(netBalance < 0 ? netBalance.signedCurrency(currency) : netBalance.currency(currency)).scaledFont(36, .heavy)
                    .lineLimit(1).minimumScaleFactor(0.6).contentTransition(.numericText())
            }
            HStack(spacing: 10) {
                miniStat(.incomeUp, totals.income)
                miniStat(.expensesDown, totals.expenses)
            }
        }
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.brand, in: RoundedRectangle(cornerRadius: 26))
        .shadow(color: Color.brand.opacity(0.45), radius: 20, y: 18)
    }

    private func miniStat(_ title: LocalizedStringResource, _ value: Decimal) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).scaledFont(12, .medium)
            Text(value.currency(currency)).scaledFont(16, .bold).lineLimit(1).minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 16))
    }

    /// INI-04.
    private var upcomingPaymentsSection: some View {
        let payments = HomeSummary.upcomingPayments(fixedItems: fixedItems, debts: debts, period: currentPeriod, calendar: calendar)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(.upcomingPayments).scaledFont(17, .bold)
                Spacer()
                Button(.seeAll) { goTo(.fixedItems) }.scaledFont(14, .semibold).foregroundStyle(Color.brandText)
            }
            if payments.isEmpty {
                Text(.noUpcomingPayments)
                    .scaledFont(13, .medium).foregroundStyle(Color.textSecondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(payments.indices, id: \.self) { index in paymentCard(payments[index]) }
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.horizontal, -20)
            }
        }
    }

    private func paymentCard(_ payment: HomeSummary.UpcomingPayment) -> some View {
        let daysLeft = calendar.dateComponents([.day], from: calendar.startOfDay(for: .now), to: payment.date).day ?? 0
        let isSoon = daysLeft <= 3
        return Button { goTo(payment.isDebt ? .debts : .fixedItems) } label: {
            VStack(alignment: .leading, spacing: 8) {
                Text(FixedItemSummary.relativeDay(payment.date, today: .now, locale: locale, calendar: calendar))
                    .scaledFont(11, .bold)
                    .foregroundStyle(isSoon ? Color.expense : Color.textSecondary)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(isSoon ? Color.expenseBackground : Color.surfaceSoft, in: Capsule())
                Text(payment.name).scaledFont(14, .semibold).lineLimit(1)
                Text(payment.amount.currency(currency)).scaledFont(15, .heavy).lineLimit(1).minimumScaleFactor(0.7)
            }
            .padding(14)
            .frame(width: 132, alignment: .leading)
            .background(Color.surface, in: RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(PressStyle())
        .accessibilityElement(children: .combine)
    }

    /// INI-05: lo mismo que la tarjeta de Deudas (DEU-01).
    private var interestCard: some View {
        let activeDebts = debts.filter { $0.balance > 0 }
        let interest = activeDebts.reduce(Decimal(0)) { $0 + $1.monthlyInterest }
        let installments = activeDebts.reduce(Decimal(0)) { $0 + $1.installment }
        let interestFraction = installments > 0 ? min(1, (interest / installments).double) : 0
        return Button { goTo(.debts) } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(.debtsInterestThisMonth).scaledFont(13, .medium).foregroundStyle(Color.textSecondary)
                        Text(interest.currency(currency)).scaledFont(24, .heavy)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").scaledFont(15, .bold).foregroundStyle(Color.textSecondary)
                }
                StackedBar(parts: [(1 - interestFraction, Color.brand), (interestFraction, Color.expenseBar)])
                HStack {
                    Text(.towardPrincipalPercent(DebtSummary.percentText(1 - interestFraction, decimals: 0, locale: locale))).foregroundStyle(Color.textSecondary)
                    Spacer()
                    Text(.interestPercent(DebtSummary.percentText(interestFraction, decimals: 0, locale: locale))).fontWeight(.bold).foregroundStyle(Color.expense)
                }
                .scaledFont(12, .medium)
            }
            .card(cornerRadius: 22, padding: 16)
        }
        .buttonStyle(PressStyle())
    }
}

#Preview {
    HomeView { _ in }.modelContainer(SeedData.inMemoryContainer())
}
