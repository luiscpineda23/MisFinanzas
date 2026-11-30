import Foundation
import SwiftData
import UserNotifications

/// Recordatorios locales de fijos (FIJ-09) y de cuotas de deudas (DEU-04). Se recalculan todos a la vez al guardar,
/// editar, borrar, marcar un pago o volver a la app, en lugar de llevar la cuenta de cada notificación.
enum ReminderScheduler {
    private static let idPrefixes = ["fixed-", "debt-"]

    static func sync(_ modelContext: ModelContext, now: Date = .now) async {
        let notificationCenter = UNUserNotificationCenter.current()
        let pending = await notificationCenter.pendingNotificationRequests().map(\.identifier)
            .filter { id in idPrefixes.contains { id.hasPrefix($0) } }
        notificationCenter.removePendingNotificationRequests(withIdentifiers: pending)

        guard let settings = try? modelContext.fetch(FetchDescriptor<AppSettings>()).first, settings.notificationsEnabled else { return }
        let fixedItems = (try? modelContext.fetch(FetchDescriptor<FixedItem>(predicate: #Predicate { $0.reminderEnabled }))) ?? []
        let debts = ((try? modelContext.fetch(FetchDescriptor<Debt>(predicate: #Predicate { $0.reminderEnabled }))) ?? [])
            .filter { $0.balance > 0 }
        guard !fixedItems.isEmpty || !debts.isEmpty,
              (try? await notificationCenter.requestAuthorization(options: [.alert, .sound])) == true
        else { return }

        let calendar = Calendar.current
        let currency = settings.baseCurrency
        let locale = settings.appLanguage.locale
        let period = FinancialPeriod.period(of: now, startDay: settings.startDay, usePreviousBusinessDay: settings.usePreviousBusinessDay, calendar: calendar)

        func schedule(_ id: String, _ title: String, _ message: String, _ frequency: Frequency, _ days: [Int], _ daysBefore: Int,
                      skip: @escaping (Date) -> Bool = { _ in false }) async {
            // shortcut: 2 avisos por elemento para no pasar el tope de 64 pendientes de iOS; con más de 32 se pierden los últimos.
            for (index, reminder) in FixedItemSummary.reminderDates(frequency, days: days, daysBefore: daysBefore, from: now, skip: skip, calendar: calendar).enumerated() {
                let content = UNMutableNotificationContent()
                content.title = title
                content.body = "\(message) \(FixedItemSummary.relativeDay(reminder.payment, today: reminder.notifyAt, locale: locale, calendar: calendar).lowercased(with: locale))."
                content.sound = .default
                let trigger = UNCalendarNotificationTrigger(
                    dateMatching: calendar.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.notifyAt), repeats: false)
                try? await notificationCenter.add(UNNotificationRequest(identifier: "\(id)-\(index)", content: content, trigger: trigger))
            }
        }

        for item in fixedItems {
            let isPaid = item.isPaid(in: period)
            let amount = item.amount.currency(currency)
            await schedule("fixed-\(item.uuid)", item.name,
                           item.isIncome ? String(.youReceiveAmount(amount), locale: locale) : String(.youPayAmount(amount), locale: locale),
                            item.frequency, item.days, item.daysBefore, skip: { isPaid && period.contains($0, calendar: calendar) })
        }
        // NuevaDeuda.dc.html: "3 días antes del día de pago".
        for debt in debts {
            await schedule("debt-\(debt.uuid)", debt.name, String(.paymentOfAmount(debt.installment.currency(currency)), locale: locale), .monthly, [debt.paymentDay], 3)
        }
    }
}
