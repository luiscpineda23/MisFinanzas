import SwiftData
import SwiftUI

/// Movimientos.dc.html (MOV-04 a MOV-08).
struct TransactionsView: View {
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Query private var settings: [AppSettings]
    /// nil = el mes financiero actual.
    @State private var chosenSelection: PeriodSelection?
    @State private var filter = TransactionFilter.all
    @State private var searchText = ""
    @State private var isPeriodPickerOpen = false
    @Environment(\.locale) private var locale

    private let calendar = Calendar.current
    private var startDay: Int { settings.first?.startDay ?? 1 }
    private var usePreviousBusinessDay: Bool { settings.first?.usePreviousBusinessDay ?? false }
    private var currency: String { settings.first?.baseCurrency ?? "COP" }
    private var currentPeriod: FinancialPeriod.Period {
        FinancialPeriod.period(of: .now, startDay: startDay, usePreviousBusinessDay: usePreviousBusinessDay, calendar: calendar)
    }
    private var activeSelection: PeriodSelection { chosenSelection ?? .period(currentPeriod.start) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(.transactions).scaledFont(26, .heavy)
                    Spacer()
                    Button { isPeriodPickerOpen = true } label: {
                        HStack(spacing: 6) {
                            Text(title).scaledFont(14, .bold)
                            Image(systemName: "chevron.down").scaledFont(12, .bold)
                        }
                        .padding(.horizontal, 12)
                        .frame(minHeight: 38)
                        .background(Color.surface, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(PressStyle())
                    .accessibilityHint(Text(.choosePeriod))
                }
                switch activeSelection {
                case .year(let year):
                    YearView(summary: TransactionSummary.yearSummary(transactions, year: year, startDay: startDay, usePreviousBusinessDay: usePreviousBusinessDay, calendar: calendar),
                             currentPeriod: currentPeriod, currency: currency)
                case .period(let start):
                    periodContent(FinancialPeriod.period(of: start, startDay: startDay, usePreviousBusinessDay: usePreviousBusinessDay, calendar: calendar))
                }
            }
            .foregroundStyle(Color.text)
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .background(Color.appBackground)
        .sheet(isPresented: $isPeriodPickerOpen) {
            PeriodPickerView(periodOptions: TransactionSummary.periodOptions(transactions, startDay: startDay, usePreviousBusinessDay: usePreviousBusinessDay, calendar: calendar),
                             yearOptions: TransactionSummary.yearOptions(transactions, startDay: startDay, usePreviousBusinessDay: usePreviousBusinessDay, calendar: calendar),
                                currentPeriod: currentPeriod,
                                selection: activeSelection, startDay: startDay, currency: currency) { chosenSelection = $0 }
        }
    }

    private var title: String {
        switch activeSelection {
        case .year(let year): String(.yearN(String(year)), locale: locale)
        case .period(let start):
            DateText.periodRange(FinancialPeriod.period(of: start, startDay: startDay, usePreviousBusinessDay: usePreviousBusinessDay, calendar: calendar), locale: locale, calendar: calendar)
        }
    }

    @ViewBuilder
    private func periodContent(_ period: FinancialPeriod.Period) -> some View {
        let allInPeriod = TransactionSummary.filtered(transactions, in: period, filter: .all, searchText: "", locale: locale, calendar: calendar)
        let matches = TransactionSummary.filtered(transactions, in: period, filter: filter, searchText: searchText, locale: locale, calendar: calendar)

        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(Color.textSecondary)
            TextField(text: $searchText, prompt: Text(.searchTransactions)) { Text(.searchTransactions) }.scaledFont(15, .medium)
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 46)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 14))

        HStack(spacing: 8) {
            ForEach(TransactionFilter.allCases, id: \.self) { option in
                Chip(title: option.title, isActive: filter == option) { withAnimation(.snappy) { filter = option } }
            }
        }

        ExpensesByCategoryCard(categories: TransactionSummary.expensesByCategory(allInPeriod), currency: currency)

        if matches.isEmpty {
            Text(allInPeriod.isEmpty ? .noTransactionsInPeriod : .noMatchingTransactions)
                .scaledFont(14, .medium)
                .foregroundStyle(Color.textSecondary)
                .frame(maxWidth: .infinity)
                .padding(.top, 24)
        }
        ForEach(TransactionSummary.groupedByDay(matches, locale: locale, calendar: calendar), id: \.title) { group in
            VStack(alignment: .leading, spacing: 6) {
                Text(group.title).scaledFont(13, .bold).foregroundStyle(Color.textSecondary).padding(.leading, 4)
                VStack(spacing: 0) {
                    ForEach(group.items) { transaction in
                        TransactionRow(transaction: transaction, currency: currency)
                        if transaction.id != group.items.last?.id { Divider().overlay(Color.surfaceSoft) }
                    }
                }
                .padding(.horizontal, 14)
                .background(Color.surface, in: RoundedRectangle(cornerRadius: 20))
            }
        }
    }
}

/// Barra de las 3 categorías principales + Otros (Movimientos.dc.html).
private struct ExpensesByCategoryCard: View {
    let categories: [(category: String, total: Decimal)]
    let currency: String
    @Environment(\.locale) private var locale

    var body: some View {
        let total = categories.reduce(Decimal(0)) { $0 + $1.total }
        if total > 0 {
            let top = categories.prefix(3).map { ($0.category.translated(locale), $0.total) }
            let othersTotal = total - top.reduce(Decimal(0)) { $0 + $1.1 }
            let parts = top.enumerated().map { ($0.element.0, $0.element.1, categoryPalette[$0.offset]) }
                + (othersTotal > 0 ? [(String(.others, locale: locale), othersTotal, Color(hex: "CBD5E1"))] : [])
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text(.expensesByCategory).scaledFont(14, .bold)
                    Spacer()
                    Text(total.currency(currency)).scaledFont(13, .bold)
                }
                StackedBar(parts: parts.map { (($0.1 / total).double, $0.2) })
                HStack {
                    ForEach(parts.indices, id: \.self) { index in
                        if index > 0 { Spacer(minLength: 4) }
                        Text(verbatim: "● ").foregroundStyle(parts[index].2)
                            + Text(verbatim: "\(parts[index].0) \(DebtSummary.percentText((parts[index].1 / total).double, decimals: 0, locale: locale))")
                    }
                }
                .scaledFont(11, .semibold)
                .foregroundStyle(Color.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            }
            .card(padding: 16)
        }
    }
}

#Preview {
    TransactionsView().modelContainer(SeedData.inMemoryContainer())
}
