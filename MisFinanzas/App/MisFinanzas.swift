import SwiftData
import SwiftUI

@main struct MisFinanzas: App {
    let contenedor: ModelContainer

    init() {
        do {
            contenedor = try ModelContainer(for: Schema(Semilla.esquema))
            // Antes del primer frame, para que @Query ya encuentre el Ajustes único.
            try Semilla.cargar(en: contenedor.mainContext)
            #if DEBUG
            if CommandLine.arguments.contains("-ejemplo") { try Semilla.cargarEjemplo(en: contenedor.mainContext) }
            #endif
        } catch {
            fatalError("No se pudo abrir la base de datos: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RaizView()
        }
        .modelContainer(contenedor)
    }
}
