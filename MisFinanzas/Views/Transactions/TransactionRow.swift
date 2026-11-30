import SwiftUI

struct TransactionRow: View {
    let transaction: Transaction
    var currency = "COP"
    /// En Inicio el subtítulo lleva el día: "Hoy · Comida" (INI-06).
    var showsDate = false
    @Environment(\.locale) private var locale

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: Self.icon(transaction))
                .scaledFont(17, .semibold)
                .foregroundStyle(transaction.isIncome ? Color.income : Color.expense)
                .frame(width: 38, height: 38)
                .background(transaction.isIncome ? Color.incomeBackground : Color.expenseBackground, in: RoundedRectangle(cornerRadius: 13))
            VStack(alignment: .leading, spacing: 1) {
                Text(transaction.note.isEmpty ? transaction.category.translated(locale) : transaction.note).scaledFont(14, .semibold)
                Text(subtitle)
                    .scaledFont(12).foregroundStyle(Color.textSecondary)
            }
            .lineLimit(1)
            Spacer(minLength: 8)
            Text(transaction.signedAmount.signedCurrency(currency))
                .scaledFont(15, .bold)
                .foregroundStyle(transaction.isIncome ? Color.income : Color.text)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .foregroundStyle(Color.text)
        .padding(.vertical, 9)
        .accessibilityElement(children: .combine)
    }

    private var subtitle: String {
        var parts = [transaction.note.isEmpty ? (transaction.isIncome ? String(.income, locale: locale) : String(.expense, locale: locale))
                                     : transaction.category.translated(locale)]
        if showsDate { parts.insert(DateText.dayTitle(transaction.date, today: .now, locale: locale, calendar: .current), at: 0) }
        if let originalAmount = transaction.originalAmount, let originalCurrency = transaction.originalCurrency { parts.append(originalAmount.currency(originalCurrency)) }
        return parts.joined(separator: " · ")
    }

    static func icon(_ transaction: Transaction) -> String {
        if transaction.isIncome { return "arrow.up" }
        switch transaction.category {
        case "Comida": return "cart"
        case "Transporte": return "car"
        case "Vivienda": return "house"
        case "Salud": return "cross.case"
        case "Ocio": return "ticket"
        case "Educación": return "book"
        case "Servicios": return "bolt"
        default: return "ellipsis"
        }
    }
}
