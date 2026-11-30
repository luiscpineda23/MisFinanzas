import Foundation
import SwiftData

/// Datos iniciales: el `AppSettings` único y los tipos de deuda predeterminados. Seguro de llamar en cada arranque.
enum SeedData {
    static let models: [any PersistentModel.Type] = [Transaction.self, FixedItem.self, FixedPayment.self, Debt.self, DebtType.self, AppSettings.self]

    static func insertDefaults(in context: ModelContext) throws {
        if try context.fetchCount(FetchDescriptor<AppSettings>()) == 0 {
            let settings = AppSettings()
            settings.language = .system
            context.insert(settings)
        }
        if try context.fetchCount(FetchDescriptor<DebtType>()) == 0 {
            for defaultType in DebtType.defaults {
                context.insert(DebtType(name: defaultType.name, colorHex: defaultType.color))
            }
        }
        try context.save()
    }

    #if DEBUG
    /// Datos de los diseños para previews y capturas. Se activa con el argumento de lanzamiento `-sample`.
    static func insertSampleData(in context: ModelContext) throws {
        guard try context.fetchCount(FetchDescriptor<Transaction>()) == 0 else { return }
        let calendar = Calendar.current
        let daysAgo = { (days: Int) in calendar.date(byAdding: .day, value: -days, to: .now)! }
        let recent: [(Decimal, Bool, String, Int, String)] = [
            (186_500, false, "Comida", 0, "Mercado"), (520_000, true, "Freelance", 1, "Proyecto Workana"),
            (120_000, false, "Transporte", 1, "Gasolina"), (6_280_000, true, "Salario", 3, ""),
            (84_000, false, "Comida", 3, "Restaurante"),
        ]
        for sample in recent {
            context.insert(Transaction(amount: sample.0, isIncome: sample.1, category: sample.2, date: daysAgo(sample.3), note: sample.4))
        }
        // Un año de historia para la vista anual.
        for month in 1...11 {
            let date = calendar.date(byAdding: .month, value: -month, to: daysAgo(3))!
            context.insert(Transaction(amount: 6_280_000, isIncome: true, category: "Salario", date: date))
            context.insert(Transaction(amount: 1_400_000, isIncome: false, category: "Vivienda", date: date, note: "Arriendo"))
            context.insert(Transaction(amount: Decimal(900_000 + month * 37_000), isIncome: false, category: "Comida", date: date, note: "Mercado"))
            context.insert(Transaction(amount: Decimal(450_000 + month % 4 * 60_000), isIncome: false, category: "Transporte", date: date))
            context.insert(Transaction(amount: 260_000, isIncome: false, category: "Servicios", date: date, note: "Servicios públicos"))
            context.insert(Transaction(amount: Decimal(180_000 + month % 3 * 90_000), isIncome: false, category: "Ocio", date: date))
        }
        // Los fijos de GastosFijos.dc.html.
        let fixedItems: [(String, Decimal, Bool, Int, Bool)] = [
            ("Arriendo", 1_400_000, false, 1, true), ("Internet hogar", 95_000, false, 5, true),
            ("Cuota tarjeta Visa", 620_000, false, 8, true), ("Plan celular", 65_000, false, 12, false),
            ("Seguro del carro", 210_000, false, 15, true), ("Servicios públicos", 260_000, false, 20, false),
            ("Salario", 6_280_000, true, 20, true), ("Arriendo del apartaestudio", 900_000, true, 5, true),
        ]
        for item in fixedItems {
            context.insert(FixedItem(name: item.0, amount: item.1, isIncome: item.2, days: [item.3], reminderEnabled: item.4))
        }
        // Las deudas de Deudas.dc.html.
        let debtTypes = try context.fetch(FetchDescriptor<DebtType>())
        let debtType = { (name: String) in debtTypes.first { $0.name == name } }
        context.insert(Debt(name: "Tarjeta Visa", balance: 3_200_000, installment: 620_000, rate: 0.285, paymentDay: 8, debtType: debtType("Tarjeta de crédito")))
        let loan = Debt(name: "Préstamo del banco", balance: 8_400_000, installment: 380_000, rate: 0.172, paymentDay: 22, debtType: debtType("Libre inversión"))
        loan.initialBalance = 12_000_000
        context.insert(loan)
        context.insert(Debt(name: "Celular", balance: 830_000, installment: 180_000, rate: 0.126, paymentDay: 15, debtType: debtType("Compra a cuotas")))
        let settings = try context.fetch(FetchDescriptor<AppSettings>()).first
        settings?.name = "Luis Carlos"
        settings?.startDay = 20
        try context.save()
    }
    #endif

    /// Contenedor en memoria para previews y pruebas.
    static func inMemoryContainer() -> ModelContainer {
        let container = try! ModelContainer(for: Schema(models), configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        try! insertDefaults(in: container.mainContext)
        return container
    }
}
