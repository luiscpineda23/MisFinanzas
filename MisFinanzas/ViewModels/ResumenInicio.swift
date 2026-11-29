import Foundation

/// Datos de Main.dc.html (INI-04).
enum ResumenInicio {
    struct Pago {
        var nombre: String
        var monto: Decimal
        var fecha: Date
        var esDeuda: Bool
    }

    /// Gastos fijos y cuotas pendientes, por fecha. Lo ya marcado en el periodo actual no aparece.
    static func proximosPagos(fijos: [Fijo], deudas: [Deuda], periodo p: PeriodoFinanciero.Periodo, hoy: Date = .now,
                              calendar cal: Calendar = .current) -> [Pago] {
        let deFijos = fijos.filter { !$0.esIngreso }.compactMap { f -> Pago? in
            let fecha = f.frecuencia.proxima(dias: f.dias, desde: hoy, calendar: cal)
            return f.pagado(en: p) && p.contiene(fecha, calendar: cal) ? nil : Pago(nombre: f.nombre, monto: f.monto, fecha: fecha, esDeuda: false)
        }
        let deDeudas = deudas.filter { $0.saldo > 0 }.compactMap { d -> Pago? in
            let fecha = Frecuencia.mensual.proxima(dias: [d.diaPago], desde: hoy, calendar: cal)
            let pagada = d.ultimoPago.map { p.contiene($0, calendar: cal) && p.contiene(fecha, calendar: cal) } ?? false
            return pagada ? nil : Pago(nombre: d.nombre, monto: min(d.cuota, d.saldo + d.interesDelMes), fecha: fecha, esDeuda: true)
        }
        return (deFijos + deDeudas).sorted { $0.fecha < $1.fecha }
    }
}
