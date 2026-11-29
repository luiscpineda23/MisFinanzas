import SwiftData
import SwiftUI

enum RutaDeuda: Hashable {
    case detalle(Deuda)
    case plan
}

/// Deudas.dc.html (DEU-01 a DEU-03, DEU-13).
struct DeudasView: View {
    @Query private var deudas: [Deuda]
    @Query private var ajustes: [Ajustes]
    @AppStorage("estrategia") private var estrategia = Estrategia.avalancha
    @State private var ruta = NavigationPath()
    @State private var nueva = false

    private var moneda: String { ajustes.first?.monedaBase ?? "COP" }

    var body: some View {
        NavigationStack(path: $ruta) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("Deudas").font(.system(size: 26, weight: .heavy))
                        Spacer()
                        BotonCuadrado(icono: "plus", etiqueta: "Agregar deuda") { nueva = true }
                    }
                    if deudas.isEmpty {
                        Text("Sin deudas registradas. Toca + para agregar la primera y ver cuántos intereses pagas.")
                            .font(.system(size: 14, weight: .medium)).foregroundStyle(Color.textoSecundario)
                            .frame(maxWidth: .infinity).padding(.top, 40).multilineTextAlignment(.center)
                    } else {
                        resumen
                        selector
                        lista
                    }
                }
                .foregroundStyle(Color.texto)
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 24)
            }
            .background(Color.fondo)
            .espacioBarra()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: RutaDeuda.self) { r in
                Group {
                    switch r {
                    case .detalle(let d): DetalleDeudaView(deuda: d) { ruta.append(RutaDeuda.plan) }
                    case .plan: PlanDePagoView()
                    }
                }
                .espacioBarra()
            }
        }
        .sheet(isPresented: $nueva) { NuevaDeudaView() }
    }

    private var activas: [Deuda] { deudas.filter { $0.saldo > 0 } }

    /// DEU-01 y DEU-13.
    private var resumen: some View {
        let suma = { (f: (Deuda) -> Decimal) in activas.reduce(Decimal(0)) { $0 + f($1) } }
        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Intereses que pagas este mes").font(.system(size: 13, weight: .medium)).foregroundStyle(Color(hex: "CBD5E1"))
                Text(suma(\.interesDelMes).moneda(moneda)).font(.system(size: 34, weight: .heavy)).foregroundStyle(Color(hex: "FDBA74"))
                    .lineLimit(1).minimumScaleFactor(0.6).contentTransition(.numericText())
            }
            HStack {
                datoOscuro("Total adeudado", suma(\.saldo))
                datoOscuro("Cuotas del mes", suma(\.cuota))
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20).padding(.vertical, 18)
        .frame(maxWidth: .infinity, alignment: .leading)
        // Oscura en los dos modos; en oscuro se separa del fondo con un borde.
        .background(Color(hex: "0F172A"), in: RoundedRectangle(cornerRadius: 26))
        .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(Color.superficieSuave.opacity(0.6)))
    }

    private func datoOscuro(_ titulo: String, _ valor: Decimal) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(titulo).font(.system(size: 12)).foregroundStyle(Color(hex: "CBD5E1"))
            Text(valor.moneda(moneda)).font(.system(size: 16, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// DEU-02.
    private var selector: some View {
        VStack(spacing: 8) {
            Segmentado(opciones: [(.avalancha, "Avalancha"), (.bolaDeNieve, "Bola de nieve")], seleccion: $estrategia)
            HStack(alignment: .top, spacing: 10) {
                Text(estrategia == .avalancha ? "Primero la de mayor tasa: es la que más intereses te cobra."
                                              : "Primero la de menor saldo: la terminas rápido y ganas impulso.")
                    .font(.system(size: 12, weight: .medium)).foregroundStyle(Color.textoSecundario)
                Spacer()
                Button("Ver plan →") { ruta.append(RutaDeuda.plan) }
                    .font(.system(size: 12, weight: .bold)).foregroundStyle(Color.acentoTexto)
            }
            .padding(.horizontal, 4)
        }
    }

    private var lista: some View {
        let orden = PlanDePago.prioridad(activas.map(\.paraPlan), estrategia).map { activas[$0] }
        let pagadas = deudas.filter { $0.saldo <= 0 }
        return VStack(spacing: 10) {
            ForEach(orden) { d in
                tarjeta(d, primera: d.id == orden.first?.id)
            }
            ForEach(pagadas) { tarjeta($0, primera: false) }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.8), value: estrategia)
    }

    /// DEU-03.
    private func tarjeta(_ d: Deuda, primera: Bool) -> some View {
        let meses = Interes.mesesRestantes(saldo: d.saldo.double, cuota: d.cuota.double, tasaMensual: d.tasaMensual)
        return NavigationLink(value: RutaDeuda.detalle(d)) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(d.nombre).font(.system(size: 15, weight: .bold))
                        Text(d.tipo?.nombre ?? "Sin tipo").font(.system(size: 11, weight: .semibold)).foregroundStyle(Color.textoSecundario)
                    }
                    .lineLimit(1)
                    if primera {
                        Text("PAGA PRIMERO").font(.system(size: 10, weight: .heavy)).foregroundStyle(Color.acentoTexto)
                            .padding(.horizontal, 7).padding(.vertical, 3)
                            .background(Color.acentoSuave, in: Capsule())
                            .fixedSize()
                    }
                    Spacer()
                    Text(d.saldo.moneda(moneda)).font(.system(size: 15, weight: .heavy)).lineLimit(1).minimumScaleFactor(0.7)
                }
                if d.saldo > 0 {
                    HStack(alignment: .top, spacing: 8) {
                        dato("Tasa", "\(ResumenDeudas.porcentaje(d.tasa)) \(d.tipoTasa.rawValue.uppercased())",
                             "\(ResumenDeudas.porcentaje(d.tasaMensual, decimales: 2)) mes")
                        dato("Interés del mes", d.interesDelMes.moneda(moneda), "de \(d.cuota.moneda(moneda))", color: .gasto)
                        dato("Terminas en", meses.map { $0 == 1 ? "1 mes" : "\($0) meses" } ?? "La cuota no alcanza", "",
                             color: meses == nil ? .gasto : .texto)
                    }
                } else {
                    Text("¡Pagada!").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.ingreso)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
            .background(Color.superficie, in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(primera ? Color.acento : .clear, lineWidth: 2))
        }
        .buttonStyle(EstiloPresion())
    }

    private func dato(_ titulo: String, _ valor: String, _ sub: String, color: Color = .texto) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(titulo).font(.system(size: 11)).foregroundStyle(Color.textoSecundario)
            Text(valor).font(.system(size: 13, weight: .bold)).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.7)
            if !sub.isEmpty { Text(sub).font(.system(size: 11)).foregroundStyle(Color.textoSecundario).lineLimit(1).minimumScaleFactor(0.8) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Botón blanco de 44 pt con ícono (agregar, volver, editar).
struct BotonCuadrado: View {
    let icono: String
    let etiqueta: String
    let accion: () -> Void

    var body: some View {
        Button(action: accion) {
            Image(systemName: icono).font(.system(size: 18, weight: .bold))
                .frame(width: 44, height: 44)
                .background(Color.superficie, in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(EstiloPresion())
        .accessibilityLabel(etiqueta)
    }
}

#Preview {
    DeudasView().modelContainer(Semilla.contenedorDePrueba())
}
