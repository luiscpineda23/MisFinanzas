import SwiftData
import SwiftUI

enum AppTab: Hashable {
    case home, transactions, fixedItems, debts
}

/// Bloqueo con Face ID (SEG-01) y las 5 pestañas con el `+` central (GEN-06).
struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.modelContext) private var modelContext
    @Query private var settings: [AppSettings]
    @State private var isLocked = true
    @State private var selectedTab = AppTab.home
    @State private var isAddingTransaction = false

    var body: some View {
        let appSettings = settings.first
        Group {
            if isLocked && appSettings?.faceID == true {
                LockView(name: appSettings?.name ?? "") { isLocked = false }
            } else {
                tabs
            }
        }
        .preferredColorScheme(appSettings?.appearance.colorScheme)
        // AJU-08: los Text se traducen con este locale, sin reiniciar la app.
        .environment(\.locale, (appSettings?.appLanguage ?? .es).locale)
        // shortcut: los tamaños de accesibilidad (AX1+) rompen el teclado y la barra de pestañas; diseñar un layout aparte si se piden.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .background { isLocked = true }
            // Al volver, los avisos se recorren: pudo empezar un periodo nuevo o pasar un aviso.
            if newPhase == .active { Task { await ReminderScheduler.sync(modelContext) } }
        }
    }

    private var tabs: some View {
        TabView(selection: $selectedTab) {
            HomeView { selectedTab = $0 }.toolbar(.hidden, for: .tabBar).tag(AppTab.home)
            TransactionsView().hidingSystemTabBar().tag(AppTab.transactions)
            FixedItemsView().hidingSystemTabBar().tag(AppTab.fixedItems)
            // Inicio y Deudas reservan el espacio dentro de su NavigationStack (ver `tabBarInset`).
            DebtsView().toolbar(.hidden, for: .tabBar).tag(AppTab.debts)
        }
        .overlay(alignment: .bottom) {
            TabBar(selection: $selectedTab) { isAddingTransaction = true }
        }
        .sheet(isPresented: $isAddingTransaction) {
            NewTransactionView()
        }
    }
}

extension View {
    /// Reserva el alto de la barra de pestañas propia, que flota encima del contenido. Un inset puesto
    /// en el TabView o en un NavigationStack no llega a las pantallas apiladas: cada una lo pone.
    func tabBarInset() -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) { Color.clear.frame(height: 56) }
    }

    fileprivate func hidingSystemTabBar() -> some View {
        toolbar(.hidden, for: .tabBar).tabBarInset()
    }
}

#Preview {
    RootView().modelContainer(SeedData.inMemoryContainer())
}
