import XCTest
@testable import MisFinanzas

final class FixedItemsTests: XCTestCase {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Bogota")!
        return calendar
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    func testPaymentsPerYear() {
        XCTAssertEqual(Frequency.monthly.paymentsPerYear, 12)
        XCTAssertEqual(Frequency.biweekly.paymentsPerYear, 24)
        XCTAssertEqual(Frequency.weekly.paymentsPerYear, 52)
        XCTAssertEqual(Frequency.yearly.paymentsPerYear, 1)
    }

    func testMonthlyAndYearlyAmounts() {
        XCTAssertEqual(Frequency.biweekly.monthlyAmount(100_000), 200_000)
        XCTAssertEqual(Frequency.monthly.yearlyAmount(120_000), 1_440_000)
    }

    func testShareOfIncome() {
        // NuevoFijo.dc.html: 120.000 mensual con 6.280.000 de ingresos fijos → 1,9 %.
        XCTAssertEqual(Frequency.share(120_000, of: 6_280_000), 0.0191, accuracy: 0.0001)
        XCTAssertEqual(Frequency.share(1, of: 0), 0)
    }

    func testNextDateMonthly() {
        XCTAssertEqual(Frequency.monthly.nextDate(days: [5], from: date(2026, 11, 29), calendar: calendar), date(2026, 12, 5))
        XCTAssertEqual(Frequency.monthly.nextDate(days: [29], from: date(2026, 11, 29), calendar: calendar), date(2026, 11, 29))
        // Día 31 en un mes de 30 días → último día del mes.
        XCTAssertEqual(Frequency.monthly.nextDate(days: [31], from: date(2026, 11, 1), calendar: calendar), date(2026, 11, 30))
        XCTAssertEqual(Frequency.monthly.nextDate(days: [30], from: date(2027, 2, 1), calendar: calendar), date(2027, 2, 28))
    }

    func testNextDateBiweekly() {
        XCTAssertEqual(Frequency.biweekly.nextDate(days: [5, 20], from: date(2026, 11, 10), calendar: calendar), date(2026, 11, 20))
        XCTAssertEqual(Frequency.biweekly.nextDate(days: [5, 20], from: date(2026, 11, 21), calendar: calendar), date(2026, 12, 5))
    }

    func testNextDateWeekly() {
        // 1 = lunes. 29 nov 2026 es domingo → el próximo lunes es el 30.
        XCTAssertEqual(Frequency.weekly.nextDate(days: [1], from: date(2026, 11, 29), calendar: calendar), date(2026, 11, 30))
        XCTAssertEqual(Frequency.weekly.nextDate(days: [7], from: date(2026, 11, 29), calendar: calendar), date(2026, 11, 29))
    }

    func testNextDateYearly() {
        // Anual usa [día, mes].
        XCTAssertEqual(Frequency.yearly.nextDate(days: [15, 3], from: date(2026, 11, 29), calendar: calendar), date(2027, 3, 15))
    }

    func testLabels() {
        XCTAssertEqual(FixedItemSummary.dayLabel(.monthly, days: [5], locale: es), "Día 5")
        XCTAssertEqual(FixedItemSummary.dayLabel(.biweekly, days: [5, 20], locale: es), "Días 5 y 20")
        XCTAssertEqual(FixedItemSummary.dayLabel(.weekly, days: [7], locale: es), "Domingo")
        XCTAssertEqual(FixedItemSummary.dayLabel(.yearly, days: [15, 3], locale: es), "15 mar")
        let today = date(2026, 11, 29)
        XCTAssertEqual(FixedItemSummary.relativeDay(today, today: today, locale: es, calendar: calendar), "Hoy")
        XCTAssertEqual(FixedItemSummary.relativeDay(date(2026, 11, 30), today: today, locale: es, calendar: calendar), "En 1 día")
        XCTAssertEqual(FixedItemSummary.relativeDay(date(2026, 12, 5), today: today, locale: es, calendar: calendar), "En 6 días")
        XCTAssertEqual(FixedItemSummary.dayLabel(.biweekly, days: [5, 20], locale: en), "Days 5 and 20")
        XCTAssertEqual(FixedItemSummary.dayLabel(.weekly, days: [7], locale: en), "Sunday")
        XCTAssertEqual(FixedItemSummary.dayLabel(.yearly, days: [15, 3], locale: en), "Mar 15")
        XCTAssertEqual(FixedItemSummary.relativeDay(date(2026, 12, 5), today: today, locale: en, calendar: calendar), "In 6 days")
    }

    func testReminderDates() {
        let now = calendar.date(from: DateComponents(year: 2026, month: 11, day: 29, hour: 12))!
        let nineAM = { (year: Int, month: Int, day: Int) in self.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 9))! }
        // Pago el 5 de dic con aviso 3 días antes → 2 dic a las 9:00, y luego el de enero.
        let reminders = FixedItemSummary.reminderDates(.monthly, days: [5], daysBefore: 3, from: now, calendar: calendar)
        XCTAssertEqual(reminders.map(\.notifyAt), [nineAM(2026, 12, 2), nineAM(2027, 1, 2)])
        XCTAssertEqual(reminders.map(\.payment), [date(2026, 12, 5), date(2027, 1, 5)])
        // El aviso del pago del 1 de dic (28 nov) ya pasó: se salta a enero.
        XCTAssertEqual(FixedItemSummary.reminderDates(.monthly, days: [1], daysBefore: 3, from: now, count: 1, calendar: calendar).map(\.payment), [date(2027, 1, 1)])
        // Un pago ya marcado en el periodo no genera aviso.
        let skipped = FixedItemSummary.reminderDates(.monthly, days: [5], daysBefore: 3, from: now, count: 1,
                                                     skip: { $0 == self.date(2026, 12, 5) }, calendar: calendar)
        XCTAssertEqual(skipped.map(\.payment), [date(2027, 1, 5)])
    }
}
