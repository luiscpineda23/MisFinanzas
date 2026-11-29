import SwiftUI

/// Hoja "Ver movimientos de…" de Movimientos.dc.html (MOV-06).
struct SelectorPeriodoView: View {
    let opcionesPeriodo: [(periodo: PeriodoFinanciero.Periodo, gastos: Decimal)]
    let opcionesAno: [(ano: Int, ahorro: Decimal)]
    let actual: PeriodoFinanciero.Periodo
    let seleccion: VistaMovimientos
    let diaInicio: Int
    let moneda: String
    let elegir: (VistaMovimientos) -> Void

    @Environment(\.dismiss) private var cerrar
    @State private var porAno = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ver movimientos de…").fuente(19, .heavy)
            Segmentado(opciones: [(false, "Mes financiero"), (true, "Año")], seleccion: $porAno)
            ScrollView {
                VStack(spacing: 4) {
                    if porAno {
                        ForEach(opcionesAno, id: \.ano) { o in
                            opcion("Año \(o.ano)", "Ahorro \(o.ahorro.moneda(moneda))",
                                   actual: o.ano == Calendar.current.component(.year, from: .now), vista: .ano(o.ano))
                        }
                    } else {
                        ForEach(opcionesPeriodo, id: \.periodo.inicio) { o in
                            let esActual = o.periodo == actual
                            opcion(Fechas.rango(o.periodo, conAno: esActual), "Gastos \(o.gastos.moneda(moneda))",
                                   actual: esActual, vista: .periodo(o.periodo.inicio))
                        }
                    }
                }
            }
            Text(diaInicio == 1 ? "Tu mes financiero va del 1 al último día del mes. Cámbialo en Ajustes."
                                : "Tu mes financiero va del día \(diaInicio) al \(diaInicio - 1). Cámbialo en Ajustes.")
                .fuente(12).foregroundStyle(Color.textoSecundario).padding(.horizontal, 4)
        }
        .foregroundStyle(Color.texto)
        .padding(.horizontal, 20)
        .padding(.top, 24)
        .padding(.bottom, 12)
        .background(Color.superficie)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(32)
        .onAppear { if case .ano = seleccion { porAno = true } }
    }

    private func opcion(_ titulo: String, _ sub: String, actual: Bool, vista: VistaMovimientos) -> some View {
        let sel = vista == seleccion
        return Button {
            elegir(vista)
            cerrar()
        } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(titulo).fuente(15, .bold)
                    Text(sub).fuente(12).foregroundStyle(Color.textoSecundario)
                }
                Spacer()
                if actual {
                    Text("ACTUAL").fuente(11, .heavy).foregroundStyle(Color.acentoTexto)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Color.acentoSuave, in: Capsule())
                }
                if sel { Image(systemName: "checkmark").fuente(16, .heavy).foregroundStyle(Color.acentoTexto) }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .background(sel ? Color.acentoSuave.opacity(0.6) : .clear, in: RoundedRectangle(cornerRadius: 14))
            .contentShape(Rectangle())
        }
        .buttonStyle(EstiloPresion())
        .accessibilityAddTraits(sel ? .isSelected : [])
    }
}
