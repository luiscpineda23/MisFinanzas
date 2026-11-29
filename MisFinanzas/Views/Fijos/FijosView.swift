import SwiftData
import SwiftUI

/// Qué abre la hoja de fijos: uno nuevo del tipo elegido o uno existente.
enum HojaFijo: Identifiable {
    case nuevo(esIngreso: Bool)
    case editar(Fijo)

    var id: String {
        switch self {
        case .nuevo(let i): "nuevo-\(i)"
        case .editar(let f): f.uuid.uuidString
        }
    }
}

/// GastosFijos.dc.html (FIJ-01 a FIJ-05).
struct FijosView: View {
    @Environment(\.modelContext) private var contexto
    @Query(sort: \Fijo.nombre) private var fijos: [Fijo]
    @Query private var ajustes: [Ajustes]
    @State private var ingresos = false
    @State private var hoja: HojaFijo?

    private let cal = Calendar.current
    private var moneda: String { ajustes.first?.monedaBase ?? "COP" }
    private var periodo: PeriodoFinanciero.Periodo {
        PeriodoFinanciero.periodo(de: .now, diaInicio: ajustes.first?.diaInicio ?? 1,
                                  habilAnterior: ajustes.first?.habilAnterior ?? false, calendar: cal)
    }

    var body: some View {
        let p = periodo
        let lista = fijos.filter { $0.esIngreso == ingresos }
            .map { (fijo: $0, proxima: $0.frecuencia.proxima(dias: $0.dias, desde: .now, calendar: cal)) }
            .sorted { $0.proxima < $1.proxima }
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text("Fijos").font(.system(size: 26, weight: .heavy))
                    Spacer()
                    Button { hoja = .nuevo(esIngreso: ingresos) } label: {
                        Image(systemName: "plus").font(.system(size: 18, weight: .bold))
                            .frame(width: 44, height: 44)
                            .background(Color.superficie, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(EstiloPresion())
                    .accessibilityLabel(ingresos ? "Agregar ingreso fijo" : "Agregar gasto fijo")
                }
                Segmentado(opciones: [(false, "Gastos"), (true, "Ingresos")], seleccion: $ingresos)
                resumen(p)
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Este mes").font(.system(size: 17, weight: .bold))
                        Spacer()
                        Text(ingresos ? "Toca ✓ cuando lo recibas" : "Toca ✓ para marcar como pagado")
                            .font(.system(size: 13, weight: .medium)).foregroundStyle(Color.textoSecundario)
                    }
                    if lista.isEmpty {
                        Text(ingresos ? "Aún no tienes ingresos fijos. Toca + para agregar uno." : "Aún no tienes gastos fijos. Toca + para agregar uno.")
                            .font(.system(size: 14, weight: .medium)).foregroundStyle(Color.textoSecundario)
                            .frame(maxWidth: .infinity).padding(.top, 24)
                    } else {
                        VStack(spacing: 0) {
                            ForEach(lista, id: \.fijo.uuid) { x in
                                fila(x.fijo, proxima: x.proxima, pagado: x.fijo.pagado(en: p))
                                if x.fijo.uuid != lista.last?.fijo.uuid { Divider().overlay(Color.superficieSuave) }
                            }
                        }
                        .padding(.horizontal, 14).padding(.vertical, 2)
                        .background(Color.superficie, in: RoundedRectangle(cornerRadius: 22))
                    }
                }
            }
            .foregroundStyle(Color.texto)
            .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 24)
        }
        .background(Color.fondo)
        .sheet(item: $hoja) { h in
            switch h {
            case .nuevo(let i): NuevoFijoView(esIngreso: i)
            case .editar(let f): NuevoFijoView(fijo: f)
            }
        }
    }

    /// FIJ-02 y FIJ-03.
    private func resumen(_ p: PeriodoFinanciero.Periodo) -> some View {
        let suma = { (fs: [Fijo]) in fs.reduce(Decimal(0)) { $0 + $1.mensual } }
        let delTipo = fijos.filter { $0.esIngreso == ingresos }
        let total = suma(delTipo)
        let hecho = suma(delTipo.filter { $0.pagado(en: p) })
        let ingresosFijos = suma(fijos.filter(\.esIngreso))
        let fraccion = ingresos ? Frecuencia.porcentaje(hecho.double, de: total.double)
                                : Frecuencia.porcentaje(total.double, de: ingresosFijos.double)
        let pct = Int((fraccion * 100).rounded())
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(ingresos ? "Ingresos fijos del mes" : "Comprometido este mes")
                        .font(.system(size: 13, weight: .medium)).foregroundStyle(Color.textoSecundario)
                    Text(total.moneda(moneda)).font(.system(size: 26, weight: .heavy))
                        .lineLimit(1).minimumScaleFactor(0.6).contentTransition(.numericText())
                }
                Spacer()
                Text(ingresos ? "+ ingresos variables" : "de \(ingresosFijos.moneda(moneda))")
                    .font(.system(size: 13, weight: .medium)).foregroundStyle(Color.textoSecundario).padding(.bottom, 4)
            }
            GeometryReader { g in
                Capsule().fill(Color.acentoSuave)
                    .overlay(alignment: .leading) {
                        Capsule().fill(ingresos ? Color.exito : Color.acento).frame(width: g.size.width * min(fraccion, 1))
                    }
            }
            .frame(height: 12)
            .animation(.smooth(duration: 0.6), value: fraccion)
            HStack {
                Text(ingresos ? "Recibido \(pct)%" : "\(pct)% de tus ingresos fijos")
                    .foregroundStyle(ingresos ? Color.ingreso : Color.acentoTexto)
                Spacer()
                Text("\(ingresos ? "Recibido" : "Pagado"): \(hecho.moneda(moneda))").foregroundStyle(Color.ingreso)
            }
            .font(.system(size: 12, weight: .semibold))
        }
        .tarjeta(radio: 24, padding: 18)
    }

    /// FIJ-04.
    private func fila(_ f: Fijo, proxima: Date, pagado: Bool) -> some View {
        let faltan = cal.dateComponents([.day], from: cal.startOfDay(for: .now), to: proxima).day ?? 0
        let estado = pagado ? (f.esIngreso ? "Recibido" : "Pagado")
            : "\(ResumenFijos.etiquetaDia(f.frecuencia, dias: f.dias)) · \(ResumenFijos.cuando(proxima, hoy: .now, calendar: cal))"
        let colorEstado: Color = pagado ? .ingreso : faltan <= 3 ? (f.esIngreso ? .ingreso : .gasto) : .textoSecundario
        let colorNombre: Color = pagado ? .textoSecundario : f.esIngreso ? .ingreso : .texto
        return HStack(spacing: 12) {
            Button { marcar(f) } label: {
                ZStack {
                    Circle().strokeBorder(pagado ? Color.exito : Color.textoSecundario.opacity(0.45), lineWidth: 2)
                        .background(Circle().fill(pagado ? Color.exito : .clear))
                    if pagado {
                        Image(systemName: "checkmark").font(.system(size: 13, weight: .heavy)).foregroundStyle(.white)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .frame(width: 30, height: 30)
                .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.success, trigger: pagado) { _, nuevo in nuevo }
            .accessibilityLabel(f.esIngreso ? "Marcar como recibido" : "Marcar como pagado")
            .accessibilityAddTraits(pagado ? .isSelected : [])

            Button { hoja = .editar(f) } label: {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(f.nombre).font(.system(size: 14, weight: .semibold)).foregroundStyle(colorNombre)
                            .strikethrough(pagado && !f.esIngreso)
                        Text(estado).font(.system(size: 12, weight: .semibold)).foregroundStyle(colorEstado)
                    }
                    .lineLimit(1)
                    Spacer(minLength: 4)
                    Text((f.esIngreso ? "+ " : "") + f.monto.moneda(moneda))
                        .font(.system(size: 15, weight: .bold)).foregroundStyle(colorNombre)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Editar")

            Button { alternarRecordatorio(f) } label: {
                Image(systemName: f.recordatorio ? "bell.fill" : "bell.slash")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(f.recordatorio ? Color.acentoTexto : Color.textoSecundario)
                    .frame(width: 34, height: 34)
                    .background(f.recordatorio ? Color.acentoSuave : Color.superficieSuave, in: RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(EstiloPresion())
            .accessibilityLabel("Recordatorio")
            .accessibilityValue(f.recordatorio ? "Activado" : "Desactivado")
        }
        .padding(.vertical, 9)
    }

    /// FIJ-05: la marca vive en un `PagoFijo` del periodo actual.
    private func marcar(_ f: Fijo) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.5)) {
            if let pago = f.pagos.first(where: { $0.inicioPeriodo == periodo.inicio }) {
                contexto.delete(pago)
            } else {
                contexto.insert(PagoFijo(inicioPeriodo: periodo.inicio, fijo: f))
            }
        }
        sincronizar()
    }

    private func alternarRecordatorio(_ f: Fijo) {
        f.recordatorio.toggle()
        sincronizar()
    }

    private func sincronizar() {
        try? contexto.save()
        Task { await Notificaciones.sincronizar(contexto) }
    }
}

#Preview {
    FijosView().modelContainer(Semilla.contenedorDePrueba())
}
