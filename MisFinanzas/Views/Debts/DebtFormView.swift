import SwiftData
import SwiftUI

/// Hoja de NuevaDeuda.dc.html, también para editar (DEU-04 a DEU-06, DEU-09).
struct DebtFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var settings: [AppSettings]
    @Query private var debtTypes: [DebtType]

    private var debt: Debt?
    @State private var debtType: DebtType?
    @State private var name = ""
    @State private var balanceDigits = ""
    @State private var installmentDigits = ""
    @State private var rateText = ""
    @State private var rateType = RateType.ea
    @State private var paymentDay = Calendar.current.component(.day, from: .now)
    @State private var reminderEnabled = true
    @State private var isPickingType = false
    @State private var isConfirmingDelete = false
    @Environment(\.locale) private var locale
    /// Al cerrar después de borrar, el detalle también se cierra.
    var onDeleted: () -> Void = {}

    init() {}

    init(debt existing: Debt, onDeleted: @escaping () -> Void = {}) {
        debt = existing
        self.onDeleted = onDeleted
        _debtType = State(initialValue: existing.debtType)
        _name = State(initialValue: existing.name)
        _balanceDigits = State(initialValue: "\(existing.balance.roundedTo(0))")
        _installmentDigits = State(initialValue: "\(existing.installment.roundedTo(0))")
        _rateText = State(initialValue: (existing.rate * 100).formatted(.number.precision(.fractionLength(0...2)).grouping(.never)
            .locale(Locale(identifier: "es_CO"))))
        _rateType = State(initialValue: existing.rateType)
        _paymentDay = State(initialValue: existing.paymentDay)
        _reminderEnabled = State(initialValue: existing.reminderEnabled)
    }

    private var balance: Decimal { Decimal(string: balanceDigits) ?? 0 }
    private var installment: Decimal { Decimal(string: installmentDigits) ?? 0 }
    /// Fracción; acepta coma o punto decimal.
    private var rate: Double { (Double(rateText.replacingOccurrences(of: ",", with: ".")) ?? 0) / 100 }
    private var currency: String { settings.first?.baseCurrency ?? "COP" }
    private var canSave: Bool {
        balance > 0 && installment > 0 && debtType != nil && !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 13) {
                HStack {
                    Text(debt == nil ? .newDebt : .editDebt).scaledFont(20, .heavy)
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").scaledFont(15, .bold)
                            .frame(width: 40, height: 40)
                            .background(Color.surfaceSoft, in: Circle())
                    }
                    .accessibilityLabel(Text(.close))
                }

                Button { isPickingType = true } label: {
                    HStack(spacing: 12) {
                        DebtTypeBadge(debtType: debtType)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(.debtType).scaledFont(11, .semibold).foregroundStyle(Color.textSecondary)
                            Text(debtType?.name.translated(locale) ?? String(.choose, locale: locale)).scaledFont(15, .bold)
                        }
                        Spacer()
                        Image(systemName: "chevron.down").scaledFont(13, .bold).foregroundStyle(Color.textSecondary)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 9)
                    .background(Color.appBackground, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(PressStyle())
                .accessibilityHint(Text(.opensDebtTypesHint))

                FormField(title: .debtName) {
                    TextField(text: $name, prompt: Text(.debtNamePlaceholder)) { Text(.debtNamePlaceholder) }.scaledFont(15, .semibold)
                }

                HStack(spacing: 10) {
                    FormField(title: debt == nil ? .currentBalance : .balance) {
                        AmountField(digits: $balanceDigits, text: balance.currency(currency), label: .currentBalance)
                    }
                    FormField(title: .monthlyPayment) {
                        AmountField(digits: $installmentDigits, text: installment.currency(currency), label: .monthlyPayment)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 10) {
                    FormField(title: .interestRate) {
                        HStack(spacing: 2) {
                            TextField(text: $rateText, prompt: Text(verbatim: "0")) { EmptyView() }
                                .keyboardType(.decimalPad)
                                .scaledFont(15, .bold)
                                .fixedSize()
                                .accessibilityLabel(Text(.interestRate))
                                .onChange(of: rateText) { _, newValue in
                                    let cleaned = String(newValue.filter { $0.isNumber || $0 == "," || $0 == "." }.prefix(6))
                                    if cleaned != newValue { rateText = cleaned }
                                }
                            Text(verbatim: "%").scaledFont(15, .bold)
                            Spacer(minLength: 4)
                            rateTypePicker
                        }
                    }
                    FormField(title: .paymentDay) { DayPicker(day: $paymentDay) }
                }
                .fixedSize(horizontal: false, vertical: true)

                previewCard

                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(.remindMeToPay).scaledFont(14, .bold)
                        Text(.remind3DaysBeforeDay(paymentDay)).scaledFont(12).foregroundStyle(Color.textSecondary)
                    }
                    Spacer()
                    Toggle(.remindMeToPay, isOn: $reminderEnabled).labelsHidden().tint(Color.success)
                }
                .padding(.horizontal, 4)

                Button(action: save) {
                    Text(.saveDebt).scaledFont(16, .heavy)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(Color.brand.opacity(canSave ? 1 : 0.4), in: RoundedRectangle(cornerRadius: 18))
                }
                .buttonStyle(PressStyle())
                .disabled(!canSave)

                if let debt = debt {
                    Button(.delete, role: .destructive) { isConfirmingDelete = true }
                        .scaledFont(15, .bold).foregroundStyle(Color.expense)
                        .confirmationDialog(.deleteItemQuestion(debt.name), isPresented: $isConfirmingDelete, titleVisibility: .visible) {
                            Button(.delete, role: .destructive) {
                                modelContext.delete(debt)
                                finish()
                                onDeleted()
                            }
                        } message: {
                            Text(.deleteDebtMessage)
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
        .sheet(isPresented: $isPickingType) { DebtTypePickerView(selection: $debtType) }
        .onAppear { if debtType == nil { debtType = debtTypes.first { $0.name == DebtType.defaults[0].name } } }
        // DEU-09: un préstamo personal no cobra intereses.
        .onChange(of: debtType) { _, newType in if newType?.name == "Préstamo personal" { rateText = "0" } }
    }

    private var rateTypePicker: some View {
        HStack(spacing: 0) {
            ForEach(RateType.allCases, id: \.self) { option in
                Button { rateType = option } label: {
                    Text(option.rawValue.uppercased()).scaledFont(10, .heavy)
                        .foregroundStyle(option == rateType ? Color.text : Color.textSecondary)
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(option == rateType ? Color.surface : .clear, in: RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(option == .ea ? .rateEffectiveAnnual : .rateMonthly))
                .accessibilityAddTraits(option == rateType ? .isSelected : [])
            }
        }
        .padding(2)
        .background(Color.surfaceSoft, in: RoundedRectangle(cornerRadius: 8))
    }

    /// DEU-05 y DEU-06.
    private var previewCard: some View {
        let monthlyRate = Interest.monthlyRate(rate, rateType: rateType)
        let interest = Interest.monthlyInterest(balance: balance.double, monthlyRate: monthlyRate)
        let capital = installment.double - interest
        // Sin saldo o sin cuota todavía no hay nada que estimar.
        let months = balance > 0 && installment > 0 ? Interest.remainingMonths(balance: balance.double, installment: installment.double, monthlyRate: monthlyRate) : nil
        let money = { (value: Double) in Decimal(value).currency(currency) }
        return VStack(alignment: .leading, spacing: 10) {
            Text(.debtPreview).scaledFont(13, .bold).foregroundStyle(Color.brandText)
            if installment > 0, balance > 0, months == nil {
                Text(.paymentDoesNotCoverInterest(money(interest)))
                    .scaledFont(13, .semibold).foregroundStyle(Color.expense)
            } else {
                HStack(alignment: .top, spacing: 8) {
                    stat(.monthInterest, money(interest),
                         String(.monthlyRate(DebtSummary.percentText(monthlyRate, decimals: 2, locale: locale)), locale: locale), color: .expense)
                    stat(.towardPrincipal, money(max(0, capital)),
                         String(.percentOfPayment(DebtSummary.percentText(installment > 0 ? max(0, capital) / installment.double : 0, decimals: 0, locale: locale)),
                                locale: locale))
                    stat(.finishIn, months.map { DebtsView.monthsText($0, locale) } ?? "—",
                         months.map { DebtSummary.monthLabel($0, from: .now, locale: locale) } ?? "", color: .income)
                }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.brandSoft, in: RoundedRectangle(cornerRadius: 20))
    }

    private func stat(_ title: LocalizedStringResource, _ value: String, _ subtitle: String, color: Color = .text) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title).scaledFont(11).foregroundStyle(Color.textSecondary)
            Text(value).scaledFont(15, .heavy).foregroundStyle(color)
                .lineLimit(1).minimumScaleFactor(0.6).contentTransition(.numericText())
            Text(subtitle).scaledFont(11).foregroundStyle(Color.textSecondary).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        if let debt = debt {
            debt.name = trimmedName
            debt.balance = balance
            // Si el saldo sube por encima del monto inicial (más compras en la tarjeta), el % pagado parte de ahí.
            debt.initialBalance = max(debt.initialBalance, balance)
            debt.installment = installment
            debt.rate = rate
            debt.rateType = rateType
            debt.paymentDay = paymentDay
            debt.reminderEnabled = reminderEnabled
            debt.debtType = debtType
        } else {
            modelContext.insert(Debt(name: trimmedName, balance: balance, installment: installment, rate: rate, rateType: rateType,
                                     paymentDay: paymentDay, reminderEnabled: reminderEnabled, debtType: debtType))
        }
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
    Color.clear.sheet(isPresented: .constant(true)) { DebtFormView() }
        .modelContainer(SeedData.inMemoryContainer())
}
