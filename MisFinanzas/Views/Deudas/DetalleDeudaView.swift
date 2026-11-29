import SwiftData
import SwiftUI

/// DetalleDeuda.dc.html (DEU-10, DEU-11).
struct DetalleDeudaView: View {
    @Environment(\.modelContext) private var contexto
    @Environment(\.dismiss) private var volver
    @Query private var ajustes: [Ajustes]
    let deuda: Deuda
    let simular: () -> Void
    @State private var editando = false
    @State private var confirmarPago = false

    private let cal = Calendar.current
    private var moneda: String { ajustes.first?.monedaBase ?? "COP" }

    var body: some View {
        // Tras borrarla desde Editar, la vista sigue viva un instante mientras vuelve a la lista.
        if deuda.isDeleted || deuda.modelContext == nil {
            Color.fondo.toolbar(.hidden, for: .navigationBar)
        } else {
            contenido
        }
    }

    @ViewBuilder
    private var contenido: some View {
        let d = deuda
        let r = d.tasaMensual
        let meses = Interes.mesesRestantes(saldo: d.saldo.double, cuota: d.cuota.double, tasaMensual: r)
        let proximo = Frecuencia.mensual.proxima(dias: [d.diaPago], desde: .now, calendar: cal)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    BotonCuadrado(icono: "chevron.left", etiqueta: "Volver") { volver() }
                    VStack(alignment: .leading, spacing: 0) {
                        Text(d.nombre).font(.system(size: 21, weight: .heavy))
                        Text(d.tipo?.nombre ?? "Sin tipo").font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.textoSecundario)
                    }
                    .lineLimit(1)
                    Spacer()
                    BotonCuadrado(icono: "pencil", etiqueta: "Editar deuda") { editando = true }
                }

                saldo

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                    celda("Tasa", "\(ResumenDeudas.porcentaje(d.tasa)) \(d.tipoTasa.rawValue.uppercased())",
                          "\(ResumenDeudas.porcentaje(r, decimales: 2)) mensual")
                    celda("Cuota", d.cuota.moneda(moneda), "Día \(d.diaPago) de cada mes")
                    celda("Próximo pago", Fechas.corta(proximo, calendar: cal),
                          ResumenFijos.cuando(proximo, hoy: .now, calendar: cal), colorSub: .gasto)
                    celda("Terminas", meses.map { ResumenDeudas.mes($0, desde: .now) } ?? "—",
                          meses.map { $0 == 1 ? "1 cuota" : "\($0) cuotas" } ?? "La cuota no alcanza")
                }

                if d.saldo > 0 {
                    reparto
                    proyeccion
                }

                HStack(spacing: 10) {
                    Button(action: simular) {
                        Text("Simular abono").frame(maxWidth: .infinity, minHeight: 52)
                            .foregroundStyle(.white).background(Color.acento, in: RoundedRectangle(cornerRadius: 16))
                    }
                    Button { confirmarPago = true } label: {
                        Text("Registrar pago").frame(maxWidth: .infinity, minHeight: 52)
                            .foregroundStyle(Color.acentoTexto).background(Color.acentoSuave, in: RoundedRectangle(cornerRadius: 16))
                    }
                    .disabled(d.saldo <= 0)
                    .confirmationDialog("Registrar el pago de \(d.cuota.moneda(moneda))", isPresented: $confirmarPago, titleVisibility: .visible) {
                        Button("Registrar pago") {
                            withAnimation(.smooth) { d.registrarPago() }
                            try? contexto.save()
                            Task { await Notificaciones.sincronizar(contexto) }
                        }
                    } message: {
                        let nuevo = Decimal(Interes.saldoTrasPago(saldo: d.saldo.double, cuota: d.cuota.double, tasaMensual: r))
                        Text("El saldo baja de \(d.saldo.moneda(moneda)) a \(nuevo.moneda(moneda)).")
                    }
                }
                .font(.system(size: 15, weight: .heavy))
                .buttonStyle(EstiloPresion())
            }
            .foregroundStyle(Color.texto)
            .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 24)
        }
        .background(Color.fondo)
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $editando) { NuevaDeudaView(deuda: d) { volver() } }
    }

    private var saldo: some View {
        let d = deuda
        let pagado = d.montoInicial > 0 ? max(0, 1 - (d.saldo / d.montoInicial).double) : 0
        return VStack(alignment: .leading, spacing: 10) {
            Text("Saldo actual").font(.system(size: 13, weight: .medium)).foregroundStyle(Color.textoSecundario)
            Text(d.saldo.moneda(moneda)).font(.system(size: 32, weight: .heavy)).padding(.top, -6)
                .lineLimit(1).minimumScaleFactor(0.6).contentTransition(.numericText())
            BarraApilada(partes: [(pagado, Color.exito), (1 - pagado, Color.superficieSuave)])
            HStack {
                Text("Llevas \(ResumenDeudas.porcentaje(pagado, decimales: 0)) pagado").foregroundStyle(Color.ingreso)
                Spacer()
                Text("de \(d.montoInicial.moneda(moneda))").foregroundStyle(Color.textoSecundario)
            }
            .font(.system(size: 12, weight: .semibold))
        }
        .tarjeta(radio: 24, padding: 18)
    }

    private func celda(_ titulo: String, _ valor: String, _ sub: String, colorSub: Color = .textoSecundario) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(titulo).font(.system(size: 12)).foregroundStyle(Color.textoSecundario)
            Text(valor).font(.system(size: 16, weight: .heavy)).lineLimit(1).minimumScaleFactor(0.7)
            Text(sub).font(.system(size: 12, weight: colorSub == .textoSecundario ? .regular : .semibold)).foregroundStyle(colorSub)
                .lineLimit(1).minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.superficie, in: RoundedRectangle(cornerRadius: 18))
    }

    /// "Así se reparte tu próxima cuota".
    private var reparto: some View {
        let d = deuda
        let interes = d.interesDelMes
        // La última cuota puede ser menor que la pactada.
        let pago = min(d.cuota, d.saldo + interes)
        let capital = max(0, pago - interes)
        let fc = pago > 0 ? (capital / pago).double : 0
        return VStack(alignment: .leading, spacing: 10) {
            Text("Así se reparte tu próxima cuota").font(.system(size: 14, weight: .bold))
            BarraApilada(partes: [(fc, Color.acento), (1 - fc, Color.gastoBarra)], alto: 12)
            HStack {
                Text("Capital \(capital.moneda(moneda)) · \(ResumenDeudas.porcentaje(fc, decimales: 0))").foregroundStyle(Color.acentoTexto)
                Spacer()
                Text("Intereses \(min(interes, pago).moneda(moneda)) · \(ResumenDeudas.porcentaje(1 - fc, decimales: 0))").foregroundStyle(Color.gasto)
            }
            .font(.system(size: 12, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
        }
        .tarjeta(radio: 22, padding: 16)
    }

    /// "Saldo proyectado": 6 barras hasta 0.
    @ViewBuilder
    private var proyeccion: some View {
        let d = deuda
        let puntos = ResumenDeudas.puntos(saldo: d.saldo.double, cuota: d.cuota.double, tasaMensual: d.tasaMensual)
        if let maximo = puntos.first?.saldo, maximo > 0 {
            VStack(alignment: .leading, spacing: 12) {
                Text("Saldo proyectado").font(.system(size: 14, weight: .bold))
                HStack(alignment: .bottom, spacing: 10) {
                    ForEach(puntos.indices, id: \.self) { i in
                        let p = puntos[i]
                        let final = i == puntos.count - 1
                        VStack(spacing: 8) {
                            UnevenRoundedRectangle(topLeadingRadius: final ? 2 : 10, bottomLeadingRadius: final ? 2 : 4,
                                                   bottomTrailingRadius: final ? 2 : 4, topTrailingRadius: final ? 2 : 10)
                                .fill(final ? Color.exito : Color.acento.opacity(1 - Double(i) * 0.14))
                                .frame(height: final ? 4 : max(4, 110 * p.saldo / maximo))
                                .frame(height: 110, alignment: .bottom)
                            Text(i == 0 ? "Hoy" : ResumenDeudas.mes(p.mes, desde: .now, corto: true, calendar: cal))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(final ? Color.ingreso : Color.textoSecundario)
                                .lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .frame(maxWidth: .infinity)
                        .accessibilityElement(children: .combine)
                        .accessibilityValue(Decimal(p.saldo).moneda(moneda))
                    }
                }
            }
            .tarjeta(radio: 22, padding: 16)
        }
    }
}
