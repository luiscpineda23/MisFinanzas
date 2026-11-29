import SwiftUI

struct FilaMovimiento: View {
    let m: Movimiento
    var moneda = "COP"
    /// En Inicio el subtítulo lleva el día: "Hoy · Comida" (INI-06).
    var conFecha = false

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: Self.icono(m))
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(m.esIngreso ? Color.ingreso : Color.gasto)
                .frame(width: 38, height: 38)
                .background(m.esIngreso ? Color.ingresoFondo : Color.gastoFondo, in: RoundedRectangle(cornerRadius: 13))
            VStack(alignment: .leading, spacing: 1) {
                Text(m.nota.isEmpty ? m.categoria : m.nota).font(.system(size: 14, weight: .semibold))
                Text(subtitulo)
                    .font(.system(size: 12)).foregroundStyle(Color.textoSecundario)
            }
            .lineLimit(1)
            Spacer(minLength: 8)
            Text(m.montoConSigno.monedaConSigno(moneda))
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(m.esIngreso ? Color.ingreso : Color.texto)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .foregroundStyle(Color.texto)
        .padding(.vertical, 9)
        .accessibilityElement(children: .combine)
    }

    private var subtitulo: String {
        var partes = [m.nota.isEmpty ? (m.esIngreso ? "Ingreso" : "Gasto") : m.categoria]
        if conFecha { partes.insert(Fechas.tituloDia(m.fecha, hoy: .now), at: 0) }
        if let o = m.montoOriginal, let c = m.monedaOriginal { partes.append(o.moneda(c)) }
        return partes.joined(separator: " · ")
    }

    static func icono(_ m: Movimiento) -> String {
        if m.esIngreso { return "arrow.up" }
        switch m.categoria {
        case "Comida": return "cart"
        case "Transporte": return "car"
        case "Vivienda": return "house"
        case "Salud": return "cross.case"
        case "Ocio": return "ticket"
        case "Educación": return "book"
        case "Servicios": return "bolt"
        default: return "ellipsis"
        }
    }
}
