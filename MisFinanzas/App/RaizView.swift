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
        // shortcut: los tamaños de accesibilidad (AX1+) rompen el teclado y la barra de pestañas; diseñar un layout aparte si se piden.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .onChange(of: fase) { _, nueva in
            if nueva == .background { bloqueada = true }
            // Al volver, los avisos se recorren: pudo empezar un periodo nuevo o pasar un aviso.
            if nueva == .active { Task { await Notificaciones.sincronizar(contexto) } }
        }
    }

    private var pestanas: some View {
        TabView(selection: $pestana) {
            InicioView { pestana = $0 }.toolbar(.hidden, for: .tabBar).tag(Pestana.inicio)
            MovimientosView().conBarra().tag(Pestana.movimientos)
            FijosView().conBarra().tag(Pestana.fijos)
            // Inicio y Deudas reservan el espacio dentro de su NavigationStack (ver `espacioBarra`).
            DeudasView().toolbar(.hidden, for: .tabBar).tag(Pestana.deudas)
        }
        .overlay(alignment: .bottom) {
            BarraDePestanas(seleccion: $pestana) { nuevoMovimiento = true }
        }
        .sheet(isPresented: $nuevoMovimiento) {
            NuevoMovimientoView()
        }
    }
}

extension View {
    /// Reserva el alto de la barra de pestañas propia, que flota encima del contenido. Un inset puesto
    /// en el TabView o en un NavigationStack no llega a las pantallas apiladas: cada una lo pone.
    func espacioBarra() -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) { Color.clear.frame(height: 56) }
    }

    fileprivate func conBarra() -> some View {
        toolbar(.hidden, for: .tabBar).espacioBarra()
    }
}

#Preview {
    RaizView().modelContainer(Semilla.contenedorDePrueba())
}
