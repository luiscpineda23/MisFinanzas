import SwiftData

/// Datos iniciales: el `Ajustes` único y los tipos de deuda predeterminados. Seguro de llamar en cada arranque.
enum Semilla {
    static let esquema: [any PersistentModel.Type] = [Movimiento.self, Fijo.self, PagoFijo.self, Deuda.self, TipoDeuda.self, Ajustes.self]

    static func cargar(en context: ModelContext) throws {
        if try context.fetchCount(FetchDescriptor<Ajustes>()) == 0 {
            context.insert(Ajustes())
        }
        if try context.fetchCount(FetchDescriptor<TipoDeuda>()) == 0 {
            for t in TipoDeuda.predeterminados {
                context.insert(TipoDeuda(nombre: t.nombre, colorHex: t.color))
            }
        }
        try context.save()
    }

    /// Contenedor en memoria para previews y pruebas.
    static func contenedorDePrueba() -> ModelContainer {
        let c = try! ModelContainer(for: Schema(esquema), configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        try! cargar(en: c.mainContext)
        return c
    }
}
