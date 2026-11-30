import SwiftUI

/// Hoja "Ver movimientos de…" de Movimientos.dc.html (MOV-06).
struct PeriodPickerView: View {
    let periodOptions: [(period: FinancialPeriod.Period, expenses: Decimal)]
    let yearOptions: [(year: Int, savings: Decimal)]
    let currentPeriod: FinancialPeriod.Period
    let selection: PeriodSelection
    let startDay: Int
    let currency: String
    let onSelect: (PeriodSelection) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var showsYears = false
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(.showTransactionsFor).scaledFont(19, .heavy)
            SegmentedPicker(options: [(false, .financialMonth), (true, .year)], selection: $showsYears)
            ScrollView {
                VStack(spacing: 4) {
                    if showsYears {
                        ForEach(yearOptions, id: \.year) { option in
                            optionRow(String(.yearN(String(option.year)), locale: locale), String(.savingsAmount(option.savings.currency(currency)), locale: locale),
                                      isCurrent: option.year == Calendar.current.component(.year, from: .now), target: .year(option.year))
                        }
                    } else {
                        ForEach(periodOptions, id: \.period.start) { option in
                            let isCurrent = option.period == currentPeriod
                            optionRow(DateText.periodRange(option.period, withYear: isCurrent, locale: locale, calendar: .current),
                                      String(.expensesAmount(option.expenses.currency(currency)), locale: locale),
                                   isCurrent: isCurrent, target: .period(option.period.start))
                        }
                    }
                }
            }
            Text(startDay == 1 ? .financialMonthRangeCalendar
                                : .financialMonthRange(startDay, startDay - 1))
                .scaledFont(12).foregroundStyle(Color.textSecondary).padding(.horizontal, 4)
        }
        .foregroundStyle(Color.text)
        .padding(.horizontal, 20)
        .padding(.top, 24)
        .padding(.bottom, 12)
        .background(Color.surface)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(32)
        .onAppear { if case .year = selection { showsYears = true } }
    }

    private func optionRow(_ title: String, _ subtitle: String, isCurrent: Bool, target: PeriodSelection) -> some View {
        let isSelected = target == selection
        return Button {
            onSelect(target)
            dismiss()
        } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).scaledFont(15, .bold)
                    Text(subtitle).scaledFont(12).foregroundStyle(Color.textSecondary)
                }
                Spacer()
                if isCurrent {
                    Text(.currentBadge).scaledFont(11, .heavy).foregroundStyle(Color.brandText)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Color.brandSoft, in: Capsule())
                }
                if isSelected { Image(systemName: "checkmark").scaledFont(16, .heavy).foregroundStyle(Color.brandText) }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .background(isSelected ? Color.brandSoft.opacity(0.6) : .clear, in: RoundedRectangle(cornerRadius: 14))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
