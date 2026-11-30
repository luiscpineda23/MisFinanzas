import SwiftData
import SwiftUI

/// Hoja "Tipo de deuda" de NuevaDeuda.dc.html (DEU-07).
struct DebtTypePickerView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \DebtType.name) private var debtTypes: [DebtType]
    @Binding var selection: DebtType?
    @State private var searchText = ""
    @Environment(\.locale) private var locale

    /// Colores para los tipos que crea el usuario.
    private static let palette = ["B45309", "0F766E", "4338CA", "A21CAF", "047857"]

    var body: some View {
        let query = DebtSummary.normalized(searchText)
        // Los predeterminados en su orden de DEU-08; los creados por el usuario, después.
        let defaultOrder = { (debtType: DebtType) in DebtType.defaults.firstIndex { $0.name == debtType.name } ?? Int.max }
        // Se busca por el nombre que se ve (traducido) y por el guardado.
        let names = { (debtType: DebtType) in [debtType.name, debtType.name.translated(locale)].map(DebtSummary.normalized) }
        let hits = debtTypes.filter { query.isEmpty || names($0).contains { $0.contains(query) } }.sorted { defaultOrder($0) < defaultOrder($1) }
        let sections: [(String, [DebtType])] = query.isEmpty
            ? [(String(.mostUsed, locale: locale), hits.filter { !$0.debts.isEmpty }.sorted { $0.debts.count > $1.debts.count }),
               (String(.all, locale: locale), hits.filter(\.debts.isEmpty))]
            : [(String(.results, locale: locale), hits)]

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(.debtType).scaledFont(19, .heavy)
                Spacer()
                Button(.done) { dismiss() }.scaledFont(15, .bold).foregroundStyle(Color.brandText)
            }
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(Color.textSecondary)
                TextField(text: $searchText, prompt: Text(.searchOrCreateType)) { Text(.searchOrCreateType) }.scaledFont(15, .medium)
                    .accessibilityLabel(Text(.searchOrCreateTypeLabel))
            }
            .padding(.horizontal, 14).frame(minHeight: 46)
            .background(Color.appBackground, in: RoundedRectangle(cornerRadius: 14))

            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    if !query.isEmpty && !debtTypes.contains(where: { names($0).contains(query) }) {
                        Button(action: createType) {
                            HStack(spacing: 12) {
                                Image(systemName: "plus").scaledFont(15, .bold).foregroundStyle(.white)
                                    .frame(width: 34, height: 34).background(Color.brand, in: RoundedRectangle(cornerRadius: 11))
                                Text(.createType(searchText.trimmingCharacters(in: .whitespaces)))
                                    .scaledFont(15, .bold).foregroundStyle(Color.brandText)
                                Spacer()
                            }
                            .padding(.horizontal, 12).padding(.vertical, 10)
                            .background(Color.brandSoft, in: RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(PressStyle())
                    }
                    ForEach(sections.filter { !$0.1.isEmpty }, id: \.0) { section in
                        Text(section.0).scaledFont(12, .bold).foregroundStyle(Color.textSecondary)
                            .padding(.horizontal, 4).padding(.top, 8).padding(.bottom, 2)
                        ForEach(section.1) { row($0) }
                    }
                }
            }
        }
        .foregroundStyle(Color.text)
        .padding(.horizontal, 20).padding(.top, 24)
        .background(Color.surface)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(32)
    }

    private func row(_ debtType: DebtType) -> some View {
        let isSelected = debtType == selection
        let debtCount = debtType.debts.count
        return Button {
            selection = debtType
            dismiss()
        } label: {
            HStack(spacing: 12) {
                DebtTypeBadge(debtType: debtType)
                VStack(alignment: .leading, spacing: 0) {
                    Text(debtType.name.translated(locale)).scaledFont(15, .semibold)
                    Text(debtCount == 0 ? .noDebtsYet : debtCount == 1 ? .oneDebt : .nDebts(debtCount))
                        .scaledFont(12).foregroundStyle(Color.textSecondary)
                }
                Spacer()
                if isSelected { Image(systemName: "checkmark").scaledFont(15, .heavy).foregroundStyle(Color.brandText) }
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(isSelected ? Color.brandSoft : .clear, in: RoundedRectangle(cornerRadius: 14))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func createType() {
        let typedName = searchText.trimmingCharacters(in: .whitespaces)
        let newType = DebtType(name: typedName.prefix(1).uppercased() + typedName.dropFirst(),
                               colorHex: Self.palette[debtTypes.count % Self.palette.count])
        modelContext.insert(newType)
        selection = newType
        dismiss()
    }
}

/// Cuadro de color con la inicial del tipo.
struct DebtTypeBadge: View {
    let debtType: DebtType?
    @Environment(\.locale) private var locale

    var body: some View {
        Text(debtType?.name.translated(locale).prefix(1).uppercased() ?? "?")
            .scaledFont(14, .heavy).foregroundStyle(.white)
            .frame(width: 34, height: 34)
            .background(Color(hex: debtType?.colorHex ?? "64748B"), in: RoundedRectangle(cornerRadius: 11))
            .accessibilityHidden(true)
    }
}
