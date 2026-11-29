import SwiftData
import SwiftUI

enum Pestana: Hashable {
    case inicio, movimientos, fijos, deudas
}

/// Bloqueo con Face ID (SEG-01) y las 5 pestañas con el `+` central (GEN-06).
struct RaizView: View {
    @Environment(\.scenePhase) private var fase
    @Environment(\.modelContext) private var contexto
    @Query private var ajustes: [Ajustes]
    @State private var bloqueada = true
    @State private var pestana = Pestana.inicio
    @State private var nuevoMovimiento = false

    var body: some View {
        let a = ajustes.first
        Group {
            if bloqueada && a?.faceID == true {
                BloqueoView(nombre: a?.nombre ?? "") { bloqueada = false }
            } else {
                pestanas
            }
        }
        .preferredColorScheme(a?.apariencia.esquema)
        .onChange(of: fase) { _, nueva in
            if nueva == .background { bloqueada = true }
            // Al volver, los avisos se recorren: pudo empezar un periodo nuevo o pasar un aviso.
            if nueva == .active { Task { await Notificaciones.sincronizar(contexto) } }
        }
    }

    private var pestanas: some View {
        TabView(selection: $pestana) {
            InicioView().tag(Pestana.inicio).toolbar(.hidden, for: .tabBar)
            MovimientosView().tag(Pestana.movimientos).toolbar(.hidden, for: .tabBar)
            FijosView().tag(Pestana.fijos).toolbar(.hidden, for: .tabBar)
            DeudasView().tag(Pestana.deudas).toolbar(.hidden, for: .tabBar)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            BarraDePestanas(seleccion: $pestana) { nuevoMovimiento = true }
        }
        .sheet(isPresented: $nuevoMovimiento) {
            NuevoMovimientoView()
        }
    }
}

#Preview {
    RaizView().modelContainer(Semilla.contenedorDePrueba())
}
