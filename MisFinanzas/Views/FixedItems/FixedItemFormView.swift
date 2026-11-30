import SwiftData
import SwiftUI

/// Hoja de NuevoFijo.dc.html, también para editar (FIJ-06 a FIJ-10).
struct FixedItemFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var fixedItems: [FixedItem]
    @Query private var settings: [AppSettings]

    private var fixedItem: FixedItem?
    @State private var isIncome: Bool
    @State private var digits: String
    @State private var name: String
    @State private var frequency: Frequency
    @State private var firstDay: Int
    @State private var secondDay: Int
    @State private var weekday: Int
    @State private var yearlyDate: Date
    @State private var reminderEnabled: Bool
    @State private var daysBefore: Int
    @State private var isConfirmingDelete = false
    @Environment(\.locale) private var locale

    private let calendar = Calendar.current

    init(isIncome: Bool = false) {
        fixedItem = nil
        _isIncome = State(initialValue: isIncome)
        _digits = State(initialValue: "")
        _name = State(initialValue: "")
        _frequency = State(initialValue: .monthly)
        _firstDay = State(initialValue: 5)
        _secondDay = State(initialValue: 20)
        _weekday = State(initialValue: 1)
        _yearlyDate = State(initialValue: .now)
        _reminderEnabled = State(initialValue: true)
        _daysBefore = State(initialValue: 3)
    }

    init(fixedItem existing: FixedItem) {
        self.init(isIncome: existing.isIncome)
        fixedItem = existing
        _digits = State(initialValue: "\(existing.amount)")
        _name = State(initialValue: existing.name)
        _frequency = State(initialValue: existing.frequency)
        switch existing.frequency {
        case .monthly: _firstDay = State(initialValue: existing.days[0])
        case .biweekly: _firstDay = State(initialValue: existing.days[0]); _secondDay = State(initialValue: existing.days[1])
        case .weekly: _weekday = State(initialValue: existing.days[0])
        case .yearly:
            let year = Calendar.current.component(.year, from: .now)
            _yearlyDate = State(initialValue: Calendar.current.date(from: DateComponents(year: year, month: existing.days[1], day: existing.days[0]))!)
        }
        _reminderEnabled = State(initialValue: existing.reminderEnabled)
        _daysBefore = State(initialValue: existing.daysBefore)
    }

    private var amount: Decimal { Decimal(string: digits) ?? 0 }
    private var days: [Int] {
        switch frequency {
        case .monthly: [firstDay]
        case .biweekly: [firstDay, secondDay]
        case .weekly: [weekday]
        case .yearly: [calendar.component(.day, from: yearlyDate), calendar.component(.month, from: yearlyDate)]
        }
    }
    private var kindColors: (strong: Color, soft: Color) { isIncome ? (.income, .incomeBackground) : (.expense, .expenseBackground) }
    private var currency: String { settings.first?.baseCurrency ?? "COP" }
    private var canSave: Bool { amount > 0 && !name.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        ScrollView {
            VStack(spacing: 13) {
                HStack {
                    Text(title).scaledFont(20, .heavy)
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").scaledFont(15, .bold)
                            .frame(width: 40, height: 40)
                            .background(Color.surfaceSoft, in: Circle())
                    }
                    .accessibilityLabel(Text(.close))
                }
                SegmentedPicker(options: [(false, .fixedExpense), (true, .fixedIncome)], selection: $isIncome) { $0 ? .income : .expense }

                VStack(spacing: 2) {
                    Text(frequency == .monthly ? .monthlyAmount : .amountPerPayment)
                        .scaledFont(13, .medium).foregroundStyle(Color.textSecondary)
                    AmountField(digits: $digits, text: (isIncome ? "+ " : "") + amount.currency(currency),
                                font: .system(size: 38, weight: .heavy), color: isIncome ? .income : .text, alignment: .center)
                }
                .padding(.vertical, 4)

                FormField(title: .name) {
                    TextField(text: $name, prompt: Text(isIncome ? .fixedIncomeNamePlaceholder : .fixedExpenseNamePlaceholder)) { Text(isIncome ? .fixedIncomeNamePlaceholder : .fixedExpenseNamePlaceholder) }
                        .scaledFont(15, .semibold)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(.repeats).scaledFont(12, .bold).foregroundStyle(Color.textSecondary).padding(.leading, 2)
                    HStack(spacing: 6) {
                        ForEach(Frequency.allCases, id: \.self) { option in
                            Button { withAnimation(.motion(.snappy)) { frequency = option } } label: {
                                Text(frequencyLabel(option)).scaledFont(13, .bold)
                                    .foregroundStyle(option == frequency ? kindColors.strong : Color.textSecondary)
                                    .frame(maxWidth: .infinity, minHeight: 36)
                                    .background(option == frequency ? kindColors.soft : Color.appBackground, in: RoundedRectangle(cornerRadius: 12))
                            }
                            .buttonStyle(PressStyle())
                            .accessibilityAddTraits(option == frequency ? .isSelected : [])
                        }
                    }
                }

                HStack(spacing: 10) {
                    switch frequency {
                    case .monthly: FormField(title: .dayOfMonth) { DayPicker(day: $firstDay) }
                    case .biweekly:
                        FormField(title: .firstDay) { DayPicker(day: $firstDay) }
                        FormField(title: .secondDay) { DayPicker(day: $secondDay) }
                    case .weekly:
                        FormField(title: .weekday) {
                            Picker(.weekday, selection: $weekday) {
                                ForEach(1...7, id: \.self) { Text(FixedItemSummary.weekdayName($0, locale: locale)).tag($0) }
                            }
                            .pickerStyle(.menu).tint(Color.text).labelsHidden().padding(.leading, -12)
                        }
                    case .yearly:
                        FormField(title: .date) {
                            DatePicker(.date, selection: $yearlyDate, displayedComponents: .date).labelsHidden()
                        }
                    }
                    if frequency != .biweekly {
                        let nextDate = frequency.nextDate(days: days, from: .now, calendar: calendar)
                        FormField(title: isIncome ? .nextIncome : .nextPayment) {
                            Text(verbatim: "\(DateText.shortDate(nextDate, locale: locale, calendar: calendar)) · \(FixedItemSummary.relativeDay(nextDate, today: .now, locale: locale, calendar: calendar))")
                                .scaledFont(15, .bold).lineLimit(1).minimumScaleFactor(0.8)
                        }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)

                reminderRow
                summaryCard

                Button(action: save) {
                    Text(isIncome ? .saveFixedIncome : .saveFixedExpense).scaledFont(16, .heavy)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(Color.brand.opacity(canSave ? 1 : 0.4), in: RoundedRectangle(cornerRadius: 18))
                }
                .buttonStyle(PressStyle())
                .disabled(!canSave)

                if fixedItem != nil {
                    Button(.delete, role: .destructive) { isConfirmingDelete = true }
                        .scaledFont(15, .bold).foregroundStyle(Color.expense)
                        .confirmationDialog(.deleteItemQuestion(name), isPresented: $isConfirmingDelete, titleVisibility: .visible) {
                            Button(.delete, role: .destructive, action: deleteItem)
                        } message: {
                            Text(.deleteFixedMessage)
                        }
                }
            }
            .foregroundStyle(Color.text)
            .padding(.horizontal, 20).padding(.top, 20).padding(.bottom, 28)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.surface)
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(32)
    }

    private var title: LocalizedStringResource {
        fixedItem == nil ? (isIncome ? .newFixedIncome : .newFixedExpense) : (isIncome ? .editFixedIncome : .editFixedExpense)
    }

    private var reminderRow: some View {
        let reminderText: LocalizedStringResource = !reminderEnabled ? .noReminder
            : isIncome ? (daysBefore == 1 ? .remindOneDayBeforeReceiving : .remindNDaysBeforeReceiving(daysBefore))
            : (daysBefore == 1 ? .remindOneDayBeforePaying : .remindNDaysBeforePaying(daysBefore))
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text(.reminder).scaledFont(14, .bold)
                Text(reminderText)
                    .scaledFont(12).foregroundStyle(Color.textSecondary)
            }
            Spacer()
            if reminderEnabled {
                HStack(spacing: 0) {
                    Button { daysBefore = max(1, daysBefore - 1) } label: { Text(verbatim: "−").frame(width: 34, height: 34) }
                        .accessibilityLabel(Text(.fewerDays)).disabled(daysBefore == 1)
                    Text(verbatim: "\(daysBefore)").scaledFont(14, .heavy).frame(minWidth: 20)
                        .contentTransition(.numericText())
                    Button { daysBefore = min(10, daysBefore + 1) } label: { Text(verbatim: "+").frame(width: 34, height: 34) }
                        .accessibilityLabel(Text(.moreDays)).disabled(daysBefore == 10)
                }
                .scaledFont(18, .bold)
                .buttonStyle(.plain)
                .background(Color.appBackground, in: RoundedRectangle(cornerRadius: 12))
                .transition(.scale.combined(with: .opacity))
            }
            Toggle(.reminder, isOn: $reminderEnabled.animation(.motion(.snappy))).labelsHidden().tint(Color.success)
        }
        .padding(.horizontal, 4)
    }

    /// FIJ-08.
    private var summaryCard: some View {
        let monthly = amount * Decimal(frequency.paymentsPerYear) / 12
        // Al editar, el propio fijo no cuenta dos veces en los ingresos fijos.
        let fixedIncome = fixedItems.filter { $0.isIncome && $0 !== fixedItem }.reduce(Decimal(0)) { $0 + $1.monthly }
        let shareText: String
        if isIncome {
            shareText = String(.amountPerMonth((fixedIncome + monthly).currency(currency)), locale: locale)
        } else if fixedIncome > 0 {
            let share = Frequency.share(monthly.double, of: fixedIncome.double)
            shareText = String(.percentPerMonth(share.formatted(.percent.precision(.fractionLength(1)).locale(locale))), locale: locale)
        } else {
            shareText = String(.noFixedIncomeShort, locale: locale)
        }
        return HStack(alignment: .top, spacing: 10) {
            stat(isIncome ? .youReceivePerYear : .youPayPerYear, (amount * Decimal(frequency.paymentsPerYear)).currency(currency))
            stat(isIncome ? .fixedIncomeBecomes : .ofYourFixedIncome, shareText)
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .background(kindColors.soft, in: RoundedRectangle(cornerRadius: 20))
        .animation(.easeInOut(duration: 0.3), value: isIncome)
    }

    private func stat(_ title: LocalizedStringResource, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title).scaledFont(11).foregroundStyle(Color.textSecondary)
            Text(value).scaledFont(16, .heavy).foregroundStyle(kindColors.strong)
                .lineLimit(1).minimumScaleFactor(0.7).contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func frequencyLabel(_ frequency: Frequency) -> LocalizedStringResource {
        switch frequency {
        case .monthly: .frequencyMonthly
        case .biweekly: .frequencyBiweekly
        case .weekly: .frequencyWeekly
        case .yearly: .frequencyYearly
        }
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        if let fixedItem = fixedItem {
            fixedItem.name = trimmedName
            fixedItem.amount = amount
            fixedItem.isIncome = isIncome
            fixedItem.frequency = frequency
            fixedItem.days = days
            fixedItem.reminderEnabled = reminderEnabled
            fixedItem.daysBefore = daysBefore
        } else {
            modelContext.insert(FixedItem(name: trimmedName, amount: amount, isIncome: isIncome, frequency: frequency, days: days,
                                          reminderEnabled: reminderEnabled, daysBefore: daysBefore))
        }
        finish()
    }

    private func deleteItem() {
        if let fixedItem = fixedItem { modelContext.delete(fixedItem) }
        finish()
    }

    private func finish() {
        try? modelContext.save()
        let context = modelContext
        Task { await ReminderScheduler.sync(context) }
        dismiss()
    }
}

#Preview {
    Color.clear.sheet(isPresented: .constant(true)) { FixedItemFormView() }
        .modelContainer(SeedData.inMemoryContainer())
}
