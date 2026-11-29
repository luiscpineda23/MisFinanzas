import SwiftData
import SwiftUI

/// BolaDeNieve.dc.html (DEU-12).
struct PlanDePagoView: View {
    @Environment(\.dismiss) private var volver
    @Query private var deudas: [Deuda]
    @Query private var ajustes: [Ajustes]
    @AppStorage("estrategia") private var estrategia = Estrategia.avalancha
    @State private var extra = 200_000.0

    private var moneda: String { ajustes.first?.monedaBase ?? "COP" }
    /// Como el diseño: montos del plan redondeados a centenas.
    private func m(_ x: Double) -> String { Decimal((x / 100).rounded() * 100).moneda(moneda) }

    var body: some View {
        let activas = deudas.filter { $0.saldo > 0 }
        let entrada = activas.map(\.paraPlan)
        let res = PlanDePago.simular(entrada, estrategia: estrategia, extra: extra)
        let otra = PlanDePago.simular(entrada, estrategia: estrategia == .avalancha ? .bolaDeNieve : .avalancha, extra: extra)
        let sinExtra = PlanDePago.simular(entrada, estrategia: estrategia, extra: 0)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    BotonCuadrado(icono: "chevron.left", etiqueta: "Volver") { volver() }
                    Text("Plan de pago").font(.system(size: 24, weight: .heavy))
                }
                Segmentado(opciones: [(.avalancha, "Avalancha"), (.bolaDeNieve, "Bola de nieve")], seleccion: $estrategia)

                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Abono extra mensual").font(.system(size: 14, weight: .bold))
                        Spacer()
                        Text(m(extra)).font(.system(size: 17, weight: .heavy)).foregroundStyle(Color.acentoTexto)
                            .contentTransition(.numericText())
                    }
                    Slider(value: $extra.animation(.snappy), in: 0...500_000, step: 50_000)
                        .tint(Color.acento)
                        .accessibilityLabel("Abono extra mensual")
                        .accessibilityValue(m(extra))
                    HStack {
                        Text(m(0))
                        Spacer()
                        Text(m(500_000))
                    }
                    .font(.system(size: 11, weight: .semibold)).foregroundStyle(Color.textoSecundario)
                }
                .tarjeta(padding: 16)

                if activas.isEmpty {
                    Text("No tienes deudas pendientes. 🎉").font(.system(size: 15, weight: .semibold))
                        .frame(maxWidth: .infinity).padding(.top, 24)
                } else {
                    resultado(res, otra: otra, sinExtra: sinExtra)
                    ordenDePago(res, activas: activas)
                }
            }
            .foregroundStyle(Color.texto)
            .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 24)
        }
        .background(Color.fondo)
        .toolbar(.hidden, for: .navigationBar)
    }

    private func resultado(_ res: PlanDePago.Resultado, otra: PlanDePago.Resultado, sinExtra: PlanDePago.Resultado) -> some View {
        let tope = res.meses >= PlanDePago.tope
        let diff = otra.intereses - res.intereses
        let nombreOtra = estrategia == .avalancha ? "Bola de nieve" : "Avalancha"
        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Libre de deudas en").font(.system(size: 13, weight: .medium))
                Text(tope ? "Más de 20 años" : "\(res.meses) meses").font(.system(size: 32, weight: .heavy))
                    .contentTransition(.numericText())
                Text(tope ? "Con estas cuotas no terminas de pagar. Sube el abono o las cuotas."
                          : "Terminas en \(ResumenDeudas.mes(res.meses, desde: .now))")
                    .font(.system(size: 14, weight: .semibold))
            }
            HStack(spacing: 10) {
                mini("Intereses totales", m(res.intereses))
                // Con abono: cuánto ahorra frente a no abonar; sin abono: frente a la otra estrategia.
                if extra > 0 {
                    mini("Ahorro por abonar", m(sinExtra.intereses - res.intereses))
                } else {
                    mini("vs. \(nombreOtra)", diff >= 0 ? "\(m(diff)) menos" : "\(m(-diff)) más")
                }
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20).padding(.vertical, 18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.acento, in: RoundedRectangle(cornerRadius: 24))
        .shadow(color: Color.acento.opacity(0.45), radius: 20, y: 18)
    }

    private func mini(_ titulo: String, _ valor: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(titulo).font(.system(size: 12, weight: .medium)).lineLimit(1).minimumScaleFactor(0.8)
            Text(valor).font(.system(size: 15, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7).contentTransition(.numericText())
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 14))
    }

    private func ordenDePago(_ res: PlanDePago.Resultado, activas: [Deuda]) -> some View {
        let orden = PlanDePago.prioridad(activas.map(\.paraPlan), estrategia)
        return VStack(alignment: .leading, spacing: 8) {
            Text("Orden de pago").font(.system(size: 17, weight: .bold))
            VStack(spacing: 0) {
                ForEach(Array(orden.enumerated()), id: \.element) { n, i in
                    let d = activas[i]
                    let fin = res.orden[n].mesFinal
                    let ultima = n == orden.count - 1
                    HStack(alignment: .top, spacing: 14) {
                        VStack(spacing: 4) {
                            Text("\(n + 1)").font(.system(size: 13, weight: .heavy)).foregroundStyle(Color.acentoTexto)
                                .frame(width: 28, height: 28).background(Color.acentoSuave, in: Circle())
                            Rectangle().fill(ultima ? .clear : Color.acentoSuave).frame(width: 2)
                        }
                        .padding(.top, 12)
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(d.nombre).font(.system(size: 14, weight: .bold))
                                Text("\(m(d.cuota.double)) de cuota · \(ResumenDeudas.porcentaje(d.tasa)) \(d.tipoTasa.rawValue.uppercased())")
                                    .font(.system(size: 12)).foregroundStyle(Color.textoSecundario)
                            }
                            .lineLimit(1)
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("Pagada en").font(.system(size: 12)).foregroundStyle(Color.textoSecundario)
                                Text(fin > 0 ? ResumenDeudas.mes(fin, desde: .now) : "—").font(.system(size: 14, weight: .heavy))
                                    .foregroundStyle(Color.ingreso).contentTransition(.numericText())
                            }
                        }
                        .padding(.vertical, 12)
                        .overlay(alignment: .bottom) { if !ultima { Divider().overlay(Color.superficieSuave) } }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 6)
            .background(Color.superficie, in: RoundedRectangle(cornerRadius: 22))
            .animation(.spring(response: 0.45, dampingFraction: 0.8), value: estrategia)
            Text("Cálculo aproximado con tus cuotas actuales. Cuando terminas una deuda, su cuota pasa a la siguiente.")
                .font(.system(size: 11)).foregroundStyle(Color.textoSecundario).padding(.horizontal, 4)
        }
    }
}
