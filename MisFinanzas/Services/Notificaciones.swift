import Foundation
import SwiftData
import UserNotifications

/// Recordatorios locales de fijos (FIJ-09). Se recalculan todos a la vez al guardar, editar, borrar,
/// marcar un pago o volver a la app, en lugar de llevar la cuenta de cada notificación.
enum Notificaciones {
    private static let prefijo = "fijo-"

    static func sincronizar(_ contexto: ModelContext, ahora: Date = .now) async {
        let centro = UNUserNotificationCenter.current()
        let pendientes = await centro.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefijo) }
        centro.removePendingNotificationRequests(withIdentifiers: pendientes)

        guard let ajustes = try? contexto.fetch(FetchDescriptor<Ajustes>()).first, ajustes.notificaciones,
              let fijos = try? contexto.fetch(FetchDescriptor<Fijo>(predicate: #Predicate { $0.recordatorio })),
              !fijos.isEmpty,
              (try? await centro.requestAuthorization(options: [.alert, .sound])) == true
        else { return }

        let cal = Calendar.current
        let periodo = PeriodoFinanciero.periodo(de: ahora, diaInicio: ajustes.diaInicio, habilAnterior: ajustes.habilAnterior, calendar: cal)
        let yaPagado = { (f: Fijo) in f.pagado(en: periodo) }
        // shortcut: 2 avisos por fijo para no pasar el tope de 64 pendientes de iOS; con más de 32 fijos se pierden los últimos.
        for f in fijos {
            let avisos = ResumenFijos.avisos(f.frecuencia, dias: f.dias, diasAntes: f.diasAntes, desde: ahora,
                                             omitir: { yaPagado(f) && periodo.contiene($0, calendar: cal) }, calendar: cal)
            for (i, a) in avisos.enumerated() {
                let c = UNMutableNotificationContent()
                c.title = f.nombre
                c.body = "\(f.esIngreso ? "Recibes" : "Pagas") \(f.monto.moneda(ajustes.monedaBase)) \(ResumenFijos.cuando(a.pago, hoy: a.aviso, calendar: cal).lowercased())."
                c.sound = .default
                let disparo = UNCalendarNotificationTrigger(
                    dateMatching: cal.dateComponents([.year, .month, .day, .hour, .minute], from: a.aviso), repeats: false)
                try? await centro.add(UNNotificationRequest(identifier: "\(prefijo)\(f.uuid)-\(i)", content: c, trigger: disparo))
            }
        }
    }
}
