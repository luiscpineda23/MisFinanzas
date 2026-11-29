import SwiftData
import SwiftUI

/// Hoja de NuevaDeuda.dc.html, también para editar (DEU-04 a DEU-06, DEU-09).
struct NuevaDeudaView: View {
    @Environment(\.modelContext) private var contexto
    @Environment(\.dismiss) private var cerrar
    @Query private var ajustes: [Ajustes]
    @Query private var tipos: [TipoDeuda]

    private var deuda: Deuda?
    @State private var tipo: TipoDeuda?
    @State private var nombre = ""
    @State private var saldoDigitos = ""
    @State private var cuotaDigitos = ""
    @State private var tasaTexto = ""
    @State private var tipoTasa = TipoTasa.ea
    @State private var diaPago = Calendar.current.component(.day, from: .now)
    @State private var recordatorio = true
    @State private var eligiendoTipo = false
    @State private var confirmarBorrado = false
    /// Al cerrar después de borrar, el detalle también se cierra.
    var alBorrar: () -> Void = {}

    init() {}

    init(deuda d: Deuda, alBorrar: @escaping () -> Void = {}) {
        deuda = d
        self.alBorrar = alBorrar
        _tipo = State(initialValue: d.tipo)
        _nombre = State(initialValue: d.nombre)
        _saldoDigitos = State(initialValue: "\(d.saldo.redondeado(0))")
        _cuotaDigitos = State(initialValue: "\(d.cuota.redondeado(0))")
        _tasaTexto = State(initialValue: (d.tasa * 100).formatted(.number.precision(.fractionLength(0...2)).grouping(.never)
            .locale(Locale(identifier: "es_CO"))))
        _tipoTasa = State(initialValue: d.tipoTasa)
        _diaPago = State(initialValue: d.diaPago)
        _recordatorio = State(initialValue: d.recordatorio)
    }

    private var saldo: Decimal { Decimal(string: saldoDigitos) ?? 0 }
    private var cuota: Decimal { Decimal(string: cuotaDigitos) ?? 0 }
    /// Fracción; acepta coma o punto decimal.
    private var tasa: Double { (Double(tasaTexto.replacingOccurrences(of: ",", with: ".")) ?? 0) / 100 }
    private var moneda: String { ajustes.first?.monedaBase ?? "COP" }
    private var listo: Bool {
        saldo > 0 && cuota > 0 && tipo != nil && !nombre.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 13) {
                HStack {
                    Text(deuda == nil ? "Nueva deuda" : "Editar deuda").font(.system(size: 20, weight: .heavy))
                    Spacer()
                    Button { cerrar() } label: {
                        Image(systemName: "xmark").font(.system(size: 15, weight: .bold))
                            .frame(width: 40, height: 40)
                            .background(Color.superficieSuave, in: Circle())
                    }
                    .accessibilityLabel("Cerrar")
                }

                Button { eligiendoTipo = true } label: {
                    HStack(spacing: 12) {
                        InicialTipo(tipo: tipo)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Tipo de deuda").font(.system(size: 11, weight: .semibold)).foregroundStyle(Color.textoSecundario)
                            Text(tipo?.nombre ?? "Elegir").font(.system(size: 15, weight: .bold))
                        }
                        Spacer()
                        Image(systemName: "chevron.down").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.textoSecundario)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 9)
                    .background(Color.fondo, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(EstiloPresion())
                .accessibilityHint("Abre la lista de tipos")

                CampoFormulario(titulo: "Nombre de la deuda") {
                    TextField("Ej: Celular, Computador, Tarjeta Visa", text: $nombre).font(.system(size: 15, weight: .semibold))
                }

                HStack(spacing: 10) {
                    CampoFormulario(titulo: deuda == nil ? "Saldo actual" : "Saldo") {
                        CampoMonto(digitos: $saldoDigitos, texto: saldo.moneda(moneda), etiqueta: "Saldo actual")
                    }
                    CampoFormulario(titulo: "Cuota mensual") {
                        CampoMonto(digitos: $cuotaDigitos, texto: cuota.moneda(moneda), etiqueta: "Cuota mensual")
                    }
                }
                .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 10) {
                    CampoFormulario(titulo: "Tasa de interés") {
                        HStack(spacing: 2) {
                            TextField("0", text: $tasaTexto)
                                .keyboardType(.decimalPad)
                                .font(.system(size: 15, weight: .bold))
                                .fixedSize()
                                .accessibilityLabel("Tasa de interés")
                                .onChange(of: tasaTexto) { _, nuevo in
                                    let limpio = String(nuevo.filter { $0.isNumber || $0 == "," || $0 == "." }.prefix(6))
                                    if limpio != nuevo { tasaTexto = limpio }
                                }
                            Text("%").font(.system(size: 15, weight: .bold))
                            Spacer(minLength: 4)
                            selectorTipoTasa
                        }
                    }
                    CampoFormulario(titulo: "Día de pago") { SelectorDia(dia: $diaPago) }
                }
                .fixedSize(horizontal: false, vertical: true)

                vistaPrevia

                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Recordarme el pago").font(.system(size: 14, weight: .bold))
                        Text("3 días antes del día \(diaPago)").font(.system(size: 12)).foregroundStyle(Color.textoSecundario)
                    }
                    Spacer()
                    Toggle("Recordarme el pago", isOn: $recordatorio).labelsHidden().tint(Color.exito)
                }
                .padding(.horizontal, 4)

                Button(action: guardar) {
                    Text("Guardar deuda").font(.system(size: 16, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(Color.acento.opacity(listo ? 1 : 0.4), in: RoundedRectangle(cornerRadius: 18))
                }
                .buttonStyle(EstiloPresion())
                .disabled(!listo)

                if let d = deuda {
                    Button("Eliminar", role: .destructive) { confirmarBorrado = true }
                        .font(.system(size: 15, weight: .bold)).foregroundStyle(Color.gasto)
                        .confirmationDialog("¿Eliminar \(d.nombre)?", isPresented: $confirmarBorrado, titleVisibility: .visible) {
                            Button("Eliminar", role: .destructive) {
                                contexto.delete(d)
                                terminar()
                                alBorrar()
                            }
                        } message: {
                            Text("También se borra su recordatorio.")
                        }
                }
            }
            .foregroundStyle(Color.texto)
            .padding(.horizontal, 20).padding(.top, 20).padding(.bottom, 28)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.superficie)
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(32)
        .sheet(isPresented: $eligiendoTipo) { SelectorTipoDeudaView(seleccion: $tipo) }
        .onAppear { if tipo == nil { tipo = tipos.first { $0.nombre == TipoDeuda.predeterminados[0].nombre } } }
        // DEU-09: un préstamo personal no cobra intereses.
        .onChange(of: tipo) { _, nuevo in if nuevo?.nombre == "Préstamo personal" { tasaTexto = "0" } }
    }

    private var selectorTipoTasa: some View {
        HStack(spacing: 0) {
            ForEach(TipoTasa.allCases, id: \.self) { t in
                Button { tipoTasa = t } label: {
                    Text(t.rawValue.uppercased()).font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(t == tipoTasa ? Color.texto : Color.textoSecundario)
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(t == tipoTasa ? Color.superficie : .clear, in: RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(t == .ea ? "Efectiva anual" : "Mes vencido")
                .accessibilityAddTraits(t == tipoTasa ? .isSelected : [])
            }
        }
        .padding(2)
        .background(Color.superficieSuave, in: RoundedRectangle(cornerRadius: 8))
    }

    /// DEU-05 y DEU-06.
    private var vistaPrevia: some View {
        let r = Interes.tasaMensual(tasa, tipo: tipoTasa)
        let interes = Interes.interesDelMes(saldo: saldo.double, tasaMensual: r)
        let capital = cuota.double - interes
        // Sin saldo o sin cuota todavía no hay nada que estimar.
        let meses = saldo > 0 && cuota > 0 ? Interes.mesesRestantes(saldo: saldo.double, cuota: cuota.double, tasaMensual: r) : nil
        let m = { (x: Double) in Decimal(x).moneda(moneda) }
        return VStack(alignment: .leading, spacing: 10) {
            Text("Así se ve esta deuda").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.acentoTexto)
            if cuota > 0, saldo > 0, meses == nil {
                Text("La cuota no alcanza a cubrir los intereses del mes (\(m(interes))). Revisa el valor.")
                    .font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.gasto)
            } else {
                HStack(alignment: .top, spacing: 8) {
                    dato("Interés del mes", m(interes), "\(ResumenDeudas.porcentaje(r, decimales: 2)) mensual", color: .gasto)
                    dato("Abono a capital", m(max(0, capital)),
                         "\(cuota > 0 ? ResumenDeudas.porcentaje(max(0, capital) / cuota.double, decimales: 0) : "0%") de la cuota")
                    dato("Terminas en", meses.map { $0 == 1 ? "1 mes" : "\($0) meses" } ?? "—",
                         meses.map { ResumenDeudas.mes($0, desde: .now) } ?? "", color: .ingreso)
                }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.acentoSuave, in: RoundedRectangle(cornerRadius: 20))
    }

    private func dato(_ titulo: String, _ valor: String, _ sub: String, color: Color = .texto) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(titulo).font(.system(size: 11)).foregroundStyle(Color.textoSecundario)
            Text(valor).font(.system(size: 15, weight: .heavy)).foregroundStyle(color)
                .lineLimit(1).minimumScaleFactor(0.6).contentTransition(.numericText())
            Text(sub).font(.system(size: 11)).foregroundStyle(Color.textoSecundario).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func guardar() {
        let n = nombre.trimmingCharacters(in: .whitespaces)
        if let d = deuda {
            d.nombre = n
            d.saldo = saldo
            // Si el saldo sube por encima del monto inicial (más compras en la tarjeta), el % pagado parte de ahí.
            d.montoInicial = max(d.montoInicial, saldo)
            d.cuota = cuota
            d.tasa = tasa
            d.tipoTasa = tipoTasa
            d.diaPago = diaPago
            d.recordatorio = recordatorio
            d.tipo = tipo
        } else {
            contexto.insert(Deuda(nombre: n, saldo: saldo, cuota: cuota, tasa: tasa, tipoTasa: tipoTasa,
                                  diaPago: diaPago, recordatorio: recordatorio, tipo: tipo))
        }
        terminar()
    }

    private func terminar() {
        try? contexto.save()
        let c = contexto
        Task { await Notificaciones.sincronizar(c) }
        cerrar()
    }
}

#Preview {
    Text("").sheet(isPresented: .constant(true)) { NuevaDeudaView() }
        .modelContainer(Semilla.contenedorDePrueba())
}
