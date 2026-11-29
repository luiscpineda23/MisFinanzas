import Foundation
import SwiftData
import UserNotifications

/// Recordatorios locales de fijos (FIJ-09) y de cuotas de deudas (DEU-04). Se recalculan todos a la vez al guardar,
/// editar, borrar, marcar un pago o volver a la app, en lugar de llevar la cuenta de cada notificación.
enum Notificaciones {
    private static let prefijos = ["fijo-", "deuda-"]

    static func sincronizar(_ contexto: ModelContext, ahora: Date = .now) async {
        let centro = UNUserNotificationCenter.current()
        let pendientes = await centro.pendingNotificationRequests().map(\.identifier)
            .filter { id in prefijos.contains { id.hasPrefix($0) } }
        centro.removePendingNotificationRequests(withIdentifiers: pendientes)

        guard let ajustes = try? contexto.fetch(FetchDescriptor<Ajustes>()).first, ajustes.notificaciones else { return }
        let fijos = (try? contexto.fetch(FetchDescriptor<Fijo>(predicate: #Predicate { $0.recordatorio }))) ?? []
        let deudas = ((try? contexto.fetch(FetchDescriptor<Deuda>(predicate: #Predicate { $0.recordatorio }))) ?? [])
            .filter { $0.saldo > 0 }
        guard !fijos.isEmpty || !deudas.isEmpty,
              (try? await centro.requestAuthorization(options: [.alert, .sound])) == true
        else { return }

        let cal = Calendar.current
        let moneda = ajustes.monedaBase
        let periodo = PeriodoFinanciero.periodo(de: ahora, diaInicio: ajustes.diaInicio, habilAnterior: ajustes.habilAnterior, calendar: cal)

        func programar(_ id: String, _ titulo: String, _ cuerpo: String, _ f: Frecuencia, _ dias: [Int], _ diasAntes: Int,
                       omitir: @escaping (Date) -> Bool = { _ in false }) async {
            // shortcut: 2 avisos por elemento para no pasar el tope de 64 pendientes de iOS; con más de 32 se pierden los últimos.
            for (i, a) in ResumenFijos.avisos(f, dias: dias, diasAntes: diasAntes, desde: ahora, omitir: omitir, calendar: cal).enumerated() {
                let c = UNMutableNotificationContent()
                c.title = titulo
                c.body = "\(cuerpo) \(ResumenFijos.cuando(a.pago, hoy: a.aviso, calendar: cal).lowercased())."
                c.sound = .default
                let disparo = UNCalendarNotificationTrigger(
                    dateMatching: cal.dateComponents([.year, .month, .day, .hour, .minute], from: a.aviso), repeats: false)
                try? await centro.add(UNNotificationRequest(identifier: "\(id)-\(i)", content: c, trigger: disparo))
            }
        }

        for f in fijos {
            let pagado = f.pagado(en: periodo)
            await programar("fijo-\(f.uuid)", f.nombre, "\(f.esIngreso ? "Recibes" : "Pagas") \(f.monto.moneda(moneda))",
                            f.frecuencia, f.dias, f.diasAntes, omitir: { pagado && periodo.contiene($0, calendar: cal) })
        }
        // NuevaDeuda.dc.html: "3 días antes del día de pago".
        for d in deudas {
            await programar("deuda-\(d.uuid)", d.nombre, "Cuota de \(d.cuota.moneda(moneda))", .mensual, [d.diaPago], 3)
        }
    }
}
