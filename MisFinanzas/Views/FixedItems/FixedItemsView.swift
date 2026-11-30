import SwiftData
import SwiftUI

/// Qué abre la hoja de fijos: uno nuevo del tipo elegido o uno existente.
enum FixedItemSheet: Identifiable {
    case create(isIncome: Bool)
    case edit(FixedItem)

    var id: String {
        switch self {
        case .create(let isIncome): "create-\(isIncome)"
        case .edit(let item): item.uuid.uuidString
        }
    }
}

/// GastosFijos.dc.html (FIJ-01 a FIJ-05).
struct FixedItemsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FixedItem.name) private var fixedItems: [FixedItem]
    @Query private var settings: [AppSettings]
    @State private var showsIncome = false
    @State private var activeSheet: FixedItemSheet?
    @Environment(\.locale) private var locale

    private let calendar = Calendar.current
    private var currency: String { settings.first?.baseCurrency ?? "COP" }
    private var period: FinancialPeriod.Period {
        FinancialPeriod.period(of: .now, startDay: settings.first?.startDay ?? 1,
                               usePreviousBusinessDay: settings.first?.usePreviousBusinessDay ?? false, calendar: calendar)
    }

    var body: some View {
        let currentPeriod = period
        let rows = fixedItems.filter { $0.isIncome == showsIncome }
            .map { (fixedItem: $0, nextDate: $0.frequency.nextDate(days: $0.days, from: .now, calendar: calendar)) }
            .sorted { $0.nextDate < $1.nextDate }
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text(.fixed).scaledFont(26, .heavy)
                    Spacer()
                    Button { activeSheet = .create(isIncome: showsIncome) } label: {
                        Image(systemName: "plus").scaledFont(18, .bold)
                            .frame(width: 44, height: 44)
                            .background(Color.surface, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(PressStyle())
                    .accessibilityLabel(Text(showsIncome ? .addFixedIncome : .addFixedExpense))
                }
                SegmentedPicker(options: [(false, .expenses), (true, .incomes)], selection: $showsIncome).entrance(1)
                summaryCard(currentPeriod).entrance(2)
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(.thisMonth).scaledFont(17, .bold)
                        Spacer()
                        Text(showsIncome ? .tapCheckWhenReceived : .tapCheckToMarkPaid)
                            .scaledFont(13, .medium).foregroundStyle(Color.textSecondary)
                    }
                    if rows.isEmpty {
                        Text(showsIncome ? .noFixedIncome : .noFixedExpenses)
                            .scaledFont(14, .medium).foregroundStyle(Color.textSecondary)
                            .frame(maxWidth: .infinity).padding(.top, 24)
                    } else {
                        VStack(spacing: 0) {
                            ForEach(rows, id: \.fixedItem.uuid) { entry in
                                row(entry.fixedItem, nextDate: entry.nextDate, isPaid: entry.fixedItem.isPaid(in: currentPeriod))
                                if entry.fixedItem.uuid != rows.last?.fixedItem.uuid { Divider().overlay(Color.surfaceSoft) }
                            }
                        }
                        .padding(.horizontal, 14).padding(.vertical, 2)
                        .background(Color.surface, in: RoundedRectangle(cornerRadius: 22))
                    }
                }
            }
            .foregroundStyle(Color.text)
            .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 24)
        }
        .background(Color.appBackground)
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .create(let isIncome): FixedItemFormView(isIncome: isIncome)
            case .edit(let item): FixedItemFormView(fixedItem: item)
            }
        }
    }

    /// FIJ-02 y FIJ-03.
    private func summaryCard(_ period: FinancialPeriod.Period) -> some View {
        let sum = { (items: [FixedItem]) in items.reduce(Decimal(0)) { $0 + $1.monthly } }
        let ofCurrentKind = fixedItems.filter { $0.isIncome == showsIncome }
        let total = sum(ofCurrentKind)
        let doneAmount = sum(ofCurrentKind.filter { $0.isPaid(in: period) })
        let fixedIncome = sum(fixedItems.filter(\.isIncome))
        let fraction = showsIncome ? Frequency.share(doneAmount.double, of: total.double)
                                : Frequency.share(total.double, of: fixedIncome.double)
        let percentText = DebtSummary.percentText(fraction, decimals: 0, locale: locale)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(showsIncome ? .monthFixedIncome : .committedThisMonth)
                        .scaledFont(13, .medium).foregroundStyle(Color.textSecondary)
                    Text(total.currency(currency)).scaledFont(26, .heavy)
                        .lineLimit(1).minimumScaleFactor(0.6).contentTransition(.numericText())
                }
                Spacer()
                Text(showsIncome ? .plusVariableIncome : .ofAmount(fixedIncome.currency(currency)))
                    .scaledFont(13, .medium).foregroundStyle(Color.textSecondary).padding(.bottom, 4)
            }
            GeometryReader { geometry in
                Capsule().fill(Color.brandSoft)
                    .overlay(alignment: .leading) {
                        Capsule().fill(showsIncome ? Color.success : Color.brand).frame(width: geometry.size.width * min(fraction, 1))
                    }
            }
            .frame(height: 12)
            .animation(.smooth(duration: 0.6), value: fraction)
            HStack {
                Text(showsIncome ? .receivedPercent(percentText) : .percentOfFixedIncome(percentText))
                    .foregroundStyle(showsIncome ? Color.income : Color.brandText)
                Spacer()
                Text(showsIncome ? .receivedAmount(doneAmount.currency(currency)) : .paidAmount(doneAmount.currency(currency))).foregroundStyle(Color.income)
            }
            .scaledFont(12, .semibold)
        }
        .card(cornerRadius: 24, padding: 18)
    }

    /// FIJ-04.
    private func row(_ item: FixedItem, nextDate: Date, isPaid: Bool) -> some View {
        let daysLeft = calendar.dateComponents([.day], from: calendar.startOfDay(for: .now), to: nextDate).day ?? 0
        let status = isPaid ? (item.isIncome ? String(.received, locale: locale) : String(.paid, locale: locale))
            : "\(FixedItemSummary.dayLabel(item.frequency, days: item.days, locale: locale)) · \(FixedItemSummary.relativeDay(nextDate, today: .now, locale: locale, calendar: calendar))"
        let statusColor: Color = isPaid ? .income : daysLeft <= 3 ? (item.isIncome ? .income : .expense) : .textSecondary
        let nameColor: Color = isPaid ? .textSecondary : item.isIncome ? .income : .text
        return HStack(spacing: 12) {
            Button { togglePaid(item) } label: {
                ZStack {
                    Circle().strokeBorder(isPaid ? Color.success : Color.textSecondary.opacity(0.45), lineWidth: 2)
                        .background(Circle().fill(isPaid ? Color.success : .clear))
                    if isPaid {
                        Image(systemName: "checkmark").scaledFont(13, .heavy).foregroundStyle(.white)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .frame(width: 30, height: 30)
                .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.success, trigger: isPaid) { _, isNowPaid in isNowPaid }
            .accessibilityLabel(Text(item.isIncome ? .markAsReceived : .markAsPaid))
            .accessibilityAddTraits(isPaid ? .isSelected : [])

            Button { activeSheet = .edit(item) } label: {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name).scaledFont(14, .semibold).foregroundStyle(nameColor)
                            .strikethrough(isPaid && !item.isIncome)
                        Text(status).scaledFont(12, .semibold).foregroundStyle(statusColor)
                    }
                    .lineLimit(1)
                    Spacer(minLength: 4)
                    Text((item.isIncome ? "+ " : "") + item.amount.currency(currency))
                        .scaledFont(15, .bold).foregroundStyle(nameColor)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text(.edit))

            Button { toggleReminder(item) } label: {
                Image(systemName: item.reminderEnabled ? "bell.fill" : "bell.slash")
                    .scaledFont(14, .semibold)
                    .foregroundStyle(item.reminderEnabled ? Color.brandText : Color.textSecondary)
                    .frame(width: 34, height: 34)
                    .background(item.reminderEnabled ? Color.brandSoft : Color.surfaceSoft, in: RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel(Text(.reminder))
            .accessibilityValue(Text(item.reminderEnabled ? .on : .off))
        }
        .padding(.vertical, 9)
    }

    /// FIJ-05: la marca vive en un `FixedPayment` del periodo actual.
    private func togglePaid(_ item: FixedItem) {
        withAnimation(.motion(.spring(response: 0.35, dampingFraction: 0.5))) {
            if let payment = item.payments.first(where: { $0.periodStart == period.start }) {
                modelContext.delete(payment)
            } else {
                modelContext.insert(FixedPayment(periodStart: period.start, fixedItem: item))
            }
        }
        sync()
    }

    private func toggleReminder(_ item: FixedItem) {
        item.reminderEnabled.toggle()
        sync()
    }

    private func sync() {
        try? modelContext.save()
        Task { await ReminderScheduler.sync(modelContext) }
    }
}

#Preview {
    FixedItemsView().modelContainer(SeedData.inMemoryContainer())
}
