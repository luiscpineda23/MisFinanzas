import XCTest
@testable import MisFinanzas

final class FinancialPeriodTests: XCTestCase {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Bogota")!
        return calendar
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    // Calendario oficial de festivos de Colombia 2026 (19, con la Virgen de Chiquinquirá el 13 jul).
    func testHolidays2026() {
        let expected = [
            date(2026, 1, 1), date(2026, 1, 12), date(2026, 3, 23), date(2026, 4, 2), date(2026, 4, 3), date(2026, 5, 1),
            date(2026, 5, 18), date(2026, 6, 8), date(2026, 6, 15), date(2026, 6, 29), date(2026, 7, 13), date(2026, 7, 20), date(2026, 8, 7),
            date(2026, 8, 17), date(2026, 10, 12), date(2026, 11, 2), date(2026, 11, 16), date(2026, 12, 8), date(2026, 12, 25),
        ]
        XCTAssertEqual(ColombianHolidays.holidays(2026, calendar: calendar), expected)
    }

    func testChiquinquiraOnlyFrom2026() {
        XCTAssertFalse(ColombianHolidays.isHoliday(date(2025, 7, 14), calendar: calendar))
        XCTAssertTrue(ColombianHolidays.isHoliday(date(2027, 7, 12), calendar: calendar))
    }

    func testPeriodFromDesign() {
        // Perfil.dc.html: hoy 29 nov 2026, inicio el 20 → "20 nov – 19 dic".
        let period = FinancialPeriod.period(of: date(2026, 11, 29), startDay: 20, usePreviousBusinessDay: false, calendar: calendar)
        XCTAssertEqual(period.start, date(2026, 11, 20))
        XCTAssertEqual(period.end, date(2026, 12, 19))
    }

    func testBeforeStartDayIsPreviousPeriod() {
        let period = FinancialPeriod.period(of: date(2026, 11, 19), startDay: 20, usePreviousBusinessDay: false, calendar: calendar)
        XCTAssertEqual(period.start, date(2026, 10, 20))
        XCTAssertEqual(period.end, date(2026, 11, 19))
    }

    func testPreviousBusinessDayForWeekend() {
        // 20 dic 2026 es domingo → el periodo empieza el viernes 18.
        let period = FinancialPeriod.period(of: date(2026, 12, 18), startDay: 20, usePreviousBusinessDay: true, calendar: calendar)
        XCTAssertEqual(period.start, date(2026, 12, 18))
        XCTAssertEqual(period.end, date(2027, 1, 19))
        // Y el periodo anterior termina el jueves 17.
        let previous = FinancialPeriod.period(of: date(2026, 12, 17), startDay: 20, usePreviousBusinessDay: true, calendar: calendar)
        XCTAssertEqual(previous.end, date(2026, 12, 17))
    }

    func testPreviousBusinessDayForHoliday() {
        // 12 oct 2026 (lunes) es festivo → el periodo empieza el viernes 9.
        let period = FinancialPeriod.period(of: date(2026, 10, 10), startDay: 12, usePreviousBusinessDay: true, calendar: calendar)
        XCTAssertEqual(period.start, date(2026, 10, 9))
    }

    func testAdjustedStartFallsInPreviousMonth() {
        // 1 ago 2026 es sábado → el periodo de agosto empieza el viernes 31 de julio.
        let period = FinancialPeriod.period(of: date(2026, 7, 31), startDay: 1, usePreviousBusinessDay: true, calendar: calendar)
        XCTAssertEqual(period.start, date(2026, 7, 31))
    }

    func testPreviousPeriods() {
        let periods = FinancialPeriod.periods(through: date(2026, 11, 29), count: 3, startDay: 20, usePreviousBusinessDay: false, calendar: calendar)
        XCTAssertEqual(periods.map(\.start), [date(2026, 11, 20), date(2026, 10, 20), date(2026, 9, 20)])
    }

    func testShiftDayWrapsAround() {
        XCTAssertEqual(FinancialPeriod.shiftDay(1, -1), 28)
        XCTAssertEqual(FinancialPeriod.shiftDay(28, 1), 1)
        XCTAssertEqual(FinancialPeriod.shiftDay(20, 1), 21)
    }

    func testNextPeriodText() {
        // Perfil.dc.html: inicio el 20, hoy 29 nov → empieza en 21 días (20 dic).
        let period = FinancialPeriod.period(of: date(2026, 11, 29), startDay: 20, usePreviousBusinessDay: false, calendar: calendar)
        XCTAssertEqual(FinancialPeriod.nextPeriodText(of: period, today: date(2026, 11, 29), locale: es, calendar: calendar),
                       "Tu próximo periodo empieza en 21 días (20 dic)")
        let endsTomorrow = FinancialPeriod.period(of: date(2026, 12, 19), startDay: 20, usePreviousBusinessDay: false, calendar: calendar)
        XCTAssertEqual(FinancialPeriod.nextPeriodText(of: endsTomorrow, today: date(2026, 12, 19), locale: es, calendar: calendar),
                       "Tu próximo periodo empieza en 1 día (20 dic)")
        XCTAssertEqual(FinancialPeriod.nextPeriodText(of: period, today: date(2026, 11, 29), locale: en, calendar: calendar),
                       "Your next period starts in 21 days (Dec 20)")
    }
}
