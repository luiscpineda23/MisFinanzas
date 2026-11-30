import SwiftData
import SwiftUI

/// Hoja de NuevoMovimiento.dc.html (MOV-01 a MOV-03).
struct NewTransactionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var settings: [AppSettings]

    @State private var isIncome = false
    @State private var digits = ""
    @State private var category = Transaction.expenseCategories[0]
    @State private var date = Date.now
    @State private var note = ""
    /// nil = la moneda base.
    @State private var currency: String?
    @State private var rates: ExchangeRates.Rates?
    @State private var isFetchingRates = false
    @State private var showsNoRatesAlert = false
    @Environment(\.locale) private var locale

    private var amount: Decimal { Decimal(string: digits) ?? 0 }
    private var base: String { settings.first?.baseCurrency ?? "COP" }
    private var foreignCurrency: String? { currency == base ? nil : currency }
    /// Cuánto vale 1 de la otra moneda en la base; nil mientras no haya tasas.
    private var rate: Decimal? { foreignCurrency.flatMap { rates?.rate($0) } }
    private var canSave: Bool { amount > 0 && (foreignCurrency == nil || rate != nil) }
    private var categories: [String] { isIncome ? Transaction.incomeCategories : Transaction.expenseCategories }
    private var kindColors: (strong: Color, soft: Color) { isIncome ? (.income, .incomeBackground) : (.expense, .expenseBackground) }

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Text(.newTransaction).scaledFont(20, .heavy)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark").scaledFont(15, .bold)
                        .frame(width: 40, height: 40)
                        .background(Color.surfaceSoft, in: Circle())
                }
                .accessibilityLabel(Text(.close))
            }

            SegmentedPicker(options: [(false, .expense), (true, .income)], selection: $isIncome) { $0 ? .income : .expense }
                .onChange(of: isIncome) { category = categories[0] }

            VStack(spacing: 2) {
                HStack(spacing: 6) {
                    Text(.amount).scaledFont(13, .medium).foregroundStyle(Color.textSecondary)
                    currencyPicker
                }
                Text((isIncome ? amount : -amount).signedCurrency(foreignCurrency ?? base))
                    .scaledFont(42, .heavy)
                    .foregroundStyle(isIncome ? Color.income : Color.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .contentTransition(.numericText())
                if foreignCurrency != nil { conversion }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                ForEach(categories, id: \.self) { option in
                    Button { category = option } label: {
                        Text(option.translated(locale)).scaledFont(12, .bold)
                            .lineLimit(1).minimumScaleFactor(0.8)
                            .foregroundStyle(option == category ? kindColors.strong : Color.textSecondary)
                            .frame(maxWidth: .infinity, minHeight: 38)
                            .background(option == category ? kindColors.soft : Color.appBackground, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(PressStyle())
                    .accessibilityAddTraits(option == category ? .isSelected : [])
                }
            }

            HStack(spacing: 8) {
                field(.date) {
                    DatePicker(.date, selection: $date, in: ...Date.now, displayedComponents: .date)
                        .labelsHidden()
                }
                field(.note) {
                    TextField(text: $note, prompt: Text(.optional)) { Text(.optional) }.scaledFont(14, .semibold)
                }
            }
            .fixedSize(horizontal: false, vertical: true)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                ForEach(Keypad.keys, id: \.self) { key in
                    Button { withAnimation(.snappy) { digits = Keypad.press(digits, key) } } label: {
                        Group {
                            if key == "⌫" { Image(systemName: "delete.left") } else { Text(key) }
                        }
                        .scaledFont(20, .bold)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(Color.appBackground, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(PressStyle())
                    .accessibilityLabel(key == "⌫" ? String(.deleteDigit, locale: locale) : key)
                }
            }

            Button(action: save) {
                Text(.saveTransaction).scaledFont(16, .heavy)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(Color.brand.opacity(canSave ? 1 : 0.4), in: RoundedRectangle(cornerRadius: 18))
            }
            .buttonStyle(PressStyle())
            .disabled(!canSave)
        }
        .foregroundStyle(Color.text)
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color.surface)
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(32)
        .task(id: foreignCurrency) {
            guard foreignCurrency != nil, rates == nil else { return }
            isFetchingRates = true
            rates = await ExchangeRates.load(base: base)
            isFetchingRates = false
            // MON-04: sin conexión ni caché no se puede convertir; se vuelve a la base.
            if rates == nil { showsNoRatesAlert = true; currency = nil }
        }
        .alert(.noRatesTitle, isPresented: $showsNoRatesAlert) {
            Button(.ok, role: .cancel) {}
        } message: {
            Text(.noRatesMessage)
        }
    }

    private var currencyPicker: some View {
        Menu {
            Picker(.currency, selection: Binding(get: { foreignCurrency ?? base }, set: { currency = $0 == base ? nil : $0 })) {
                ForEach(ExchangeRates.currencies, id: \.self) { Text($0) }
            }
        } label: {
            HStack(spacing: 2) {
                Text(foreignCurrency ?? base)
                Image(systemName: "chevron.down").scaledFont(9, .bold)
            }
            .scaledFont(11, .heavy).foregroundStyle(Color.brandText)
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(Color.brandSoft, in: Capsule())
        }
        .accessibilityLabel(Text(.currencyCode(foreignCurrency ?? base)))
    }

    /// "≈ $ 200.000 · Tasa del 28 nov · ExchangeRate-API" (MON-02 a MON-04).
    private var conversion: some View {
        Group {
            if let rate = rate, let rates {
                HStack(spacing: 4) {
                    Text(.conversionRateFrom(ExchangeRates.convert(amount, rate: rate).currency(base), DateText.shortDate(rates.date, locale: locale, calendar: .current)))
                    Link(destination: ExchangeRates.provider) { Text(verbatim: "ExchangeRate-API").underline() }
                }
            } else if isFetchingRates {
                Text(.fetchingRate)
            } else {
                Text(.noRateForCurrency(foreignCurrency ?? ""))
            }
        }
        .scaledFont(12, .medium).foregroundStyle(Color.textSecondary)
    }

    private func field(_ title: LocalizedStringResource, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).scaledFont(11, .semibold).foregroundStyle(Color.textSecondary)
            content()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 56, maxHeight: .infinity, alignment: .leading)
        .background(Color.appBackground, in: RoundedRectangle(cornerRadius: 14))
    }

    private func save() {
        let transaction = Transaction(amount: amount, isIncome: isIncome, category: category, date: date,
                                      note: note.trimmingCharacters(in: .whitespacesAndNewlines))
        // MON-02: se convierte ahora y se guarda la tasa; los totales ya no dependen de tasas futuras.
        if let foreignCode = foreignCurrency, let rate = rate {
            transaction.amount = ExchangeRates.convert(amount, rate: rate)
            transaction.originalAmount = amount
            transaction.originalCurrency = foreignCode
            transaction.rateUsed = rate
        }
        modelContext.insert(transaction)
        dismiss()
    }
}

#Preview {
    Color.clear.sheet(isPresented: .constant(true)) { NewTransactionView() }
        .modelContainer(SeedData.inMemoryContainer())
}
