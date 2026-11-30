import SwiftUI

/// Barra de Main.dc.html: 4 pestañas y el `+` central elevado de 60 pt.
struct TabBar: View {
    @Binding var selection: AppTab
    var onNewTransaction: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            item(.home, .home, "house")
            item(.transactions, .transactions, "list.bullet")
            Button(action: onNewTransaction) {
                Image(systemName: "plus")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 60, height: 60)
                    .background(Color.brand, in: RoundedRectangle(cornerRadius: 22))
                    .shadow(color: Color.brand.opacity(0.6), radius: 12, y: 12)
            }
            .accessibilityLabel(Text(.newTransaction))
            .offset(y: -26)
            .frame(maxWidth: .infinity)
            item(.fixedItems, .fixed, "calendar")
            item(.debts, .debts, "creditcard")
        }
        .padding(.top, 10)
        .frame(height: 56, alignment: .top)
        .background {
            Color.surface.opacity(0.94)
                .overlay(alignment: .top) { Color.surfaceSoft.frame(height: 1) }
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private func item(_ tab: AppTab, _ title: LocalizedStringResource, _ icon: String) -> some View {
        let isActive = selection == tab
        return Button { selection = tab } label: {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 21, weight: isActive ? .semibold : .regular))
                    .frame(height: 24)
                Text(title).font(.system(size: 11, weight: isActive ? .bold : .semibold))
            }
            .foregroundStyle(isActive ? Color.brandText : Color.textSecondary)
            .frame(maxWidth: .infinity, minHeight: 44)
        }
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }
}
