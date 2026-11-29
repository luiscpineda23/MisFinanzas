import Foundation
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

    #if DEBUG
    /// Datos de los diseños para previews y capturas. Se activa con el argumento de lanzamiento `-ejemplo`.
    static func cargarEjemplo(en context: ModelContext) throws {
        guard try context.fetchCount(FetchDescriptor<Movimiento>()) == 0 else { return }
        let cal = Calendar.current
        let hace = { (dias: Int) in cal.date(byAdding: .day, value: -dias, to: .now)! }
        let recientes: [(Decimal, Bool, String, Int, String)] = [
            (186_500, false, "Comida", 0, "Mercado"), (520_000, true, "Freelance", 1, "Proyecto Workana"),
            (120_000, false, "Transporte", 1, "Gasolina"), (6_280_000, true, "Salario", 3, ""),
            (84_000, false, "Comida", 3, "Restaurante"),
        ]
        for r in recientes {
            context.insert(Movimiento(monto: r.0, esIngreso: r.1, categoria: r.2, fecha: hace(r.3), nota: r.4))
        }
        // Un año de historia para la vista anual.
        for mes in 1...11 {
            let f = cal.date(byAdding: .month, value: -mes, to: hace(3))!
            context.insert(Movimiento(monto: 6_280_000, esIngreso: true, categoria: "Salario", fecha: f))
            context.insert(Movimiento(monto: 1_400_000, esIngreso: false, categoria: "Vivienda", fecha: f, nota: "Arriendo"))
            context.insert(Movimiento(monto: Decimal(900_000 + mes * 37_000), esIngreso: false, categoria: "Comida", fecha: f, nota: "Mercado"))
            context.insert(Movimiento(monto: Decimal(450_000 + mes % 4 * 60_000), esIngreso: false, categoria: "Transporte", fecha: f))
            context.insert(Movimiento(monto: 260_000, esIngreso: false, categoria: "Servicios", fecha: f, nota: "Servicios públicos"))
            context.insert(Movimiento(monto: Decimal(180_000 + mes % 3 * 90_000), esIngreso: false, categoria: "Ocio", fecha: f))
        }
        // Los fijos de GastosFijos.dc.html.
        let fijos: [(String, Decimal, Bool, Int, Bool)] = [
            ("Arriendo", 1_400_000, false, 1, true), ("Internet hogar", 95_000, false, 5, true),
            ("Cuota tarjeta Visa", 620_000, false, 8, true), ("Plan celular", 65_000, false, 12, false),
            ("Seguro del carro", 210_000, false, 15, true), ("Servicios públicos", 260_000, false, 20, false),
            ("Salario", 6_280_000, true, 20, true), ("Arriendo del apartaestudio", 900_000, true, 5, true),
        ]
        for f in fijos {
            context.insert(Fijo(nombre: f.0, monto: f.1, esIngreso: f.2, dias: [f.3], recordatorio: f.4))
        }
        // Las deudas de Deudas.dc.html.
        let tipos = try context.fetch(FetchDescriptor<TipoDeuda>())
        let tipo = { (n: String) in tipos.first { $0.nombre == n } }
        context.insert(Deuda(nombre: "Tarjeta Visa", saldo: 3_200_000, cuota: 620_000, tasa: 0.285, diaPago: 8, tipo: tipo("Tarjeta de crédito")))
        let prestamo = Deuda(nombre: "Préstamo del banco", saldo: 8_400_000, cuota: 380_000, tasa: 0.172, diaPago: 22, tipo: tipo("Libre inversión"))
        prestamo.montoInicial = 12_000_000
        context.insert(prestamo)
        context.insert(Deuda(nombre: "Celular", saldo: 830_000, cuota: 180_000, tasa: 0.126, diaPago: 15, tipo: tipo("Compra a cuotas")))
        let a = try context.fetch(FetchDescriptor<Ajustes>()).first
        a?.nombre = "Luis Carlos"
        a?.diaInicio = 20
        try context.save()
    }
    #endif

    /// Contenedor en memoria para previews y pruebas.
    static func contenedorDePrueba() -> ModelContainer {
        let c = try! ModelContainer(for: Schema(esquema), configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        try! cargar(en: c.mainContext)
        return c
    }
}
