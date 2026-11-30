import SwiftData
import XCTest
@testable import MisFinanzas

@MainActor
final class SeedDataTests: XCTestCase {
    func testInsertsDefaultsOnce() throws {
        let container = SeedData.inMemoryContainer()
        try SeedData.insertDefaults(in: container.mainContext)
        XCTAssertEqual(try container.mainContext.fetchCount(FetchDescriptor<AppSettings>()), 1)
        XCTAssertEqual(try container.mainContext.fetchCount(FetchDescriptor<DebtType>()), 7)
    }

    func testDebtTypeUsageAndRate() throws {
        let container = SeedData.inMemoryContainer() // el contexto no retiene su contenedor
        let context = container.mainContext
        let creditCardType = try context.fetch(FetchDescriptor<DebtType>(predicate: #Predicate { $0.name == "Tarjeta de crédito" })).first!
        let debt = Debt(name: "Visa", balance: 3_200_000, installment: 620_000, rate: 0.285, paymentDay: 8, debtType: creditCardType)
        context.insert(debt)
        try context.save()
        XCTAssertEqual(creditCardType.debts.count, 1)
        XCTAssertEqual(debt.monthlyRate, 0.0211164218, accuracy: 1e-9)
        XCTAssertEqual(debt.planInput.balance, 3_200_000)
    }

    func testInitials() {
        let appSettings = AppSettings()
        XCTAssertEqual(appSettings.initials, "?")
        appSettings.name = "  luis carlos pineda "
        XCTAssertEqual(appSettings.initials, "LC")
    }
}
