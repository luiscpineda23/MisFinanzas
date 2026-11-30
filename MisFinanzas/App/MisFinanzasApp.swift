import SwiftData
import SwiftUI

@main struct MisFinanzasApp: App {
    let container: ModelContainer

    init() {
        do {
            var useSampleData = false
            #if DEBUG
            useSampleData = CommandLine.arguments.contains("-sample")
            #endif
            // Con -sample la base vive en memoria: cada arranque empieza igual y no toca los datos reales.
            // Store con nombre propio: los modelos se renombraron al inglés y el default.store viejo no migra.
            container = try ModelContainer(for: Schema(SeedData.models), configurations: ModelConfiguration("MisFinanzas", isStoredInMemoryOnly: useSampleData))
            // Antes del primer frame, para que @Query ya encuentre el AppSettings único.
            try SeedData.insertDefaults(in: container.mainContext)
            #if DEBUG
            if useSampleData { try SeedData.insertSampleData(in: container.mainContext) }
            #endif
        } catch {
            fatalError("No se pudo abrir la base de datos: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(container)
    }
}
