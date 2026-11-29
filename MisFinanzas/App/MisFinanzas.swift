import SwiftData
import SwiftUI

@main struct MisFinanzas: App {
    let contenedor: ModelContainer

    init() {
        do {
            var ejemplo = false
            #if DEBUG
            ejemplo = CommandLine.arguments.contains("-ejemplo")
            #endif
            // Con -ejemplo la base vive en memoria: cada arranque empieza igual y no toca los datos reales.
            contenedor = try ModelContainer(for: Schema(Semilla.esquema), configurations: ModelConfiguration(isStoredInMemoryOnly: ejemplo))
            // Antes del primer frame, para que @Query ya encuentre el Ajustes único.
            try Semilla.cargar(en: contenedor.mainContext)
            #if DEBUG
            if ejemplo { try Semilla.cargarEjemplo(en: contenedor.mainContext) }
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
