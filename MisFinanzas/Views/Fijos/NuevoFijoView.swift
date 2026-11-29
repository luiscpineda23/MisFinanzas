import SwiftData
import SwiftUI

/// Hoja de NuevoFijo.dc.html, también para editar (FIJ-06 a FIJ-10).
struct NuevoFijoView: View {
    @Environment(\.modelContext) private var contexto
    @Environment(\.dismiss) private var cerrar
    @Query private var fijos: [Fijo]
    @Query private var ajustes: [Ajustes]

    private var fijo: Fijo?
    @State private var esIngreso: Bool
    @State private var digitos: String
    @State private var nombre: String
    @State private var frecuencia: Frecuencia
    @State private var dia1: Int
    @State private var dia2: Int
    @State private var diaSemana: Int
    @State private var fechaAnual: Date
    @State private var recordatorio: Bool
    @State private var diasAntes: Int
    @State private var confirmarBorrado = false
    @FocusState private var montoEnfocado: Bool

    private let cal = Calendar.current

    init(esIngreso: Bool = false) {
        fijo = nil
        _esIngreso = State(initialValue: esIngreso)
        _digitos = State(initialValue: "")
        _nombre = State(initialValue: "")
        _frecuencia = State(initialValue: .mensual)
        _dia1 = State(initialValue: 5)
        _dia2 = State(initialValue: 20)
        _diaSemana = State(initialValue: 1)
        _fechaAnual = State(initialValue: .now)
        _recordatorio = State(initialValue: true)
        _diasAntes = State(initialValue: 3)
    }

    init(fijo f: Fijo) {
        self.init(esIngreso: f.esIngreso)
        fijo = f
        _digitos = State(initialValue: "\(f.monto)")
        _nombre = State(initialValue: f.nombre)
        _frecuencia = State(initialValue: f.frecuencia)
        switch f.frecuencia {
        case .mensual: _dia1 = State(initialValue: f.dias[0])
        case .quincenal: _dia1 = State(initialValue: f.dias[0]); _dia2 = State(initialValue: f.dias[1])
        case .semanal: _diaSemana = State(initialValue: f.dias[0])
        case .anual:
            let ano = Calendar.current.component(.year, from: .now)
            _fechaAnual = State(initialValue: Calendar.current.date(from: DateComponents(year: ano, month: f.dias[1], day: f.dias[0]))!)
        }
        _recordatorio = State(initialValue: f.recordatorio)
        _diasAntes = State(initialValue: f.diasAntes)
    }

    private var monto: Decimal { Decimal(string: digitos) ?? 0 }
    private var dias: [Int] {
        switch frecuencia {
        case .mensual: [dia1]
        case .quincenal: [dia1, dia2]
        case .semanal: [diaSemana]
        case .anual: [cal.component(.day, from: fechaAnual), cal.component(.month, from: fechaAnual)]
        }
    }
    private var tinte: (fuerte: Color, suave: Color) { esIngreso ? (.ingreso, .ingresoFondo) : (.gasto, .gastoFondo) }
    private var moneda: String { ajustes.first?.monedaBase ?? "COP" }
    private var listo: Bool { monto > 0 && !nombre.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        ScrollView {
            VStack(spacing: 13) {
                HStack {
                    Text(titulo).font(.system(size: 20, weight: .heavy))
                    Spacer()
                    Button { cerrar() } label: {
                        Image(systemName: "xmark").font(.system(size: 15, weight: .bold))
                            .frame(width: 40, height: 40)
                            .background(Color.superficieSuave, in: Circle())
                    }
                    .accessibilityLabel("Cerrar")
                }
                Segmentado(opciones: [(false, "Gasto fijo"), (true, "Ingreso fijo")], seleccion: $esIngreso) { $0 ? .ingreso : .gasto }

                // El campo real es invisible; encima se ve el monto con formato.
                VStack(spacing: 2) {
                    Text(frecuencia == .mensual ? "Monto mensual" : "Monto por pago")
                        .font(.system(size: 13, weight: .medium)).foregroundStyle(Color.textoSecundario)
                    ZStack {
                        Text((esIngreso ? "+ " : "") + monto.moneda(moneda))
                            .font(.system(size: 38, weight: .heavy))
                            .foregroundStyle(esIngreso ? Color.ingreso : Color.texto)
                            .lineLimit(1).minimumScaleFactor(0.5)
                            .accessibilityHidden(true)
                        TextField("", text: $digitos)
                            .accessibilityLabel("Monto")
                            .keyboardType(.numberPad)
                            .focused($montoEnfocado)
                            .foregroundStyle(.clear).tint(.clear)
                            .multilineTextAlignment(.center)
                            .accessibilityValue(monto.moneda(moneda))
                            .onChange(of: digitos) { _, nuevo in
                                let limpio = String(nuevo.filter(\.isNumber).drop { $0 == "0" }.prefix(Teclado.maxDigitos))
                                if limpio != nuevo { digitos = limpio }
                            }
                    }
                }
                .padding(.vertical, 4)
                .contentShape(Rectangle())
                .onTapGesture { montoEnfocado = true }

                campo("Nombre") {
                    TextField(esIngreso ? "Ej: Salario, Arriendo que recibo" : "Ej: Arriendo, Internet, Gimnasio", text: $nombre)
                        .font(.system(size: 15, weight: .semibold))
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Se repite").font(.system(size: 12, weight: .bold)).foregroundStyle(Color.textoSecundario).padding(.leading, 2)
                    HStack(spacing: 6) {
                        ForEach(Frecuencia.allCases, id: \.self) { f in
                            Button { withAnimation(.snappy) { frecuencia = f } } label: {
                                Text(f.rawValue.capitalized).font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(f == frecuencia ? tinte.fuerte : Color.textoSecundario)
                                    .frame(maxWidth: .infinity, minHeight: 36)
                                    .background(f == frecuencia ? tinte.suave : Color.fondo, in: RoundedRectangle(cornerRadius: 12))
                            }
                            .buttonStyle(EstiloPresion())
                            .accessibilityAddTraits(f == frecuencia ? .isSelected : [])
                        }
                    }
                }

                HStack(spacing: 10) {
                    switch frecuencia {
                    case .mensual: campo("Día del mes") { selectorDia($dia1) }
                    case .quincenal:
                        campo("Primer día") { selectorDia($dia1) }
                        campo("Segundo día") { selectorDia($dia2) }
                    case .semanal:
                        campo("Día de la semana") {
                            Picker("Día de la semana", selection: $diaSemana) {
                                ForEach(1...7, id: \.self) { Text(ResumenFijos.diasSemana[$0 - 1]).tag($0) }
                            }
                            .pickerStyle(.menu).tint(Color.texto).labelsHidden().padding(.leading, -12)
                        }
                    case .anual:
                        campo("Fecha") {
                            DatePicker("Fecha", selection: $fechaAnual, displayedComponents: .date).labelsHidden()
                                .environment(\.locale, Locale(identifier: "es_CO"))
                        }
                    }
                    if frecuencia != .quincenal {
                        let proxima = frecuencia.proxima(dias: dias, desde: .now, calendar: cal)
                        campo(esIngreso ? "Próximo ingreso" : "Próximo pago") {
                            Text("\(Fechas.corta(proxima, calendar: cal)) · \(ResumenFijos.cuando(proxima, hoy: .now, calendar: cal))")
                                .font(.system(size: 15, weight: .bold)).lineLimit(1).minimumScaleFactor(0.8)
                        }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)

                filaRecordatorio
                tarjetaResumen

                Button(action: guardar) {
                    Text(esIngreso ? "Guardar ingreso fijo" : "Guardar gasto fijo").font(.system(size: 16, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(Color.acento.opacity(listo ? 1 : 0.4), in: RoundedRectangle(cornerRadius: 18))
                }
                .buttonStyle(EstiloPresion())
                .disabled(!listo)

                if fijo != nil {
                    Button("Eliminar", role: .destructive) { confirmarBorrado = true }
                        .font(.system(size: 15, weight: .bold)).foregroundStyle(Color.gasto)
                        .confirmationDialog("¿Eliminar \(nombre)?", isPresented: $confirmarBorrado, titleVisibility: .visible) {
                            Button("Eliminar", role: .destructive, action: borrar)
                        } message: {
                            Text("También se borra su historial de pagos y su recordatorio.")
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
    }

    private var titulo: String {
        fijo == nil ? (esIngreso ? "Nuevo ingreso fijo" : "Nuevo gasto fijo") : (esIngreso ? "Editar ingreso fijo" : "Editar gasto fijo")
    }

    private var filaRecordatorio: some View {
        let d = diasAntes == 1 ? "1 día" : "\(diasAntes) días"
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Recordatorio").font(.system(size: 14, weight: .bold))
                Text(recordatorio ? (esIngreso ? "Te aviso \(d) antes de que llegue" : "Te aviso \(d) antes de pagar") : "Sin recordatorio")
                    .font(.system(size: 12)).foregroundStyle(Color.textoSecundario)
            }
            Spacer()
            if recordatorio {
                HStack(spacing: 0) {
                    Button { diasAntes = max(1, diasAntes - 1) } label: { Text("−").frame(width: 34, height: 34) }
                        .accessibilityLabel("Menos días").disabled(diasAntes == 1)
                    Text("\(diasAntes)").font(.system(size: 14, weight: .heavy)).frame(minWidth: 20)
                        .contentTransition(.numericText())
                    Button { diasAntes = min(10, diasAntes + 1) } label: { Text("+").frame(width: 34, height: 34) }
                        .accessibilityLabel("Más días").disabled(diasAntes == 10)
                }
                .font(.system(size: 18, weight: .bold))
                .buttonStyle(.plain)
                .background(Color.fondo, in: RoundedRectangle(cornerRadius: 12))
                .transition(.scale.combined(with: .opacity))
            }
            Toggle("Recordatorio", isOn: $recordatorio.animation(.snappy)).labelsHidden().tint(Color.exito)
        }
        .padding(.horizontal, 4)
    }

    /// FIJ-08.
    private var tarjetaResumen: some View {
        let mensual = monto * Decimal(frecuencia.pagosPorAno) / 12
        // Al editar, el propio fijo no cuenta dos veces en los ingresos fijos.
        let ingresosFijos = fijos.filter { $0.esIngreso && $0 !== fijo }.reduce(Decimal(0)) { $0 + $1.mensual }
        let compartido: String
        if esIngreso {
            compartido = "\((ingresosFijos + mensual).moneda(moneda))/mes"
        } else if ingresosFijos > 0 {
            let pct = Frecuencia.porcentaje(mensual.double, de: ingresosFijos.double) * 100
            compartido = "\(pct.formatted(.number.precision(.fractionLength(1)).locale(Locale(identifier: "es_CO"))))% al mes"
        } else {
            compartido = "Sin ingresos fijos"
        }
        return HStack(alignment: .top, spacing: 10) {
            dato(esIngreso ? "Recibes al año" : "Pagas al año", (monto * Decimal(frecuencia.pagosPorAno)).moneda(moneda))
            dato(esIngreso ? "Tus ingresos fijos quedan en" : "De tus ingresos fijos", compartido)
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .background(tinte.suave, in: RoundedRectangle(cornerRadius: 20))
        .animation(.easeInOut(duration: 0.3), value: esIngreso)
    }

    private func dato(_ titulo: String, _ valor: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(titulo).font(.system(size: 11)).foregroundStyle(Color.textoSecundario)
            Text(valor).font(.system(size: 16, weight: .heavy)).foregroundStyle(tinte.fuerte)
                .lineLimit(1).minimumScaleFactor(0.7).contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func selectorDia(_ dia: Binding<Int>) -> some View {
        Picker("Día", selection: dia) {
            ForEach(1...31, id: \.self) { Text("\($0)").tag($0) }
        }
        .pickerStyle(.menu).tint(Color.texto).labelsHidden().padding(.leading, -12)
    }

    private func campo(_ titulo: String, @ViewBuilder contenido: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(titulo).font(.system(size: 11, weight: .semibold)).foregroundStyle(Color.textoSecundario)
            contenido()
        }
        .padding(.horizontal, 14).padding(.vertical, 9)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Color.fondo, in: RoundedRectangle(cornerRadius: 14))
    }

    private func guardar() {
        let n = nombre.trimmingCharacters(in: .whitespaces)
        if let f = fijo {
            f.nombre = n
            f.monto = monto
            f.esIngreso = esIngreso
            f.frecuencia = frecuencia
            f.dias = dias
            f.recordatorio = recordatorio
            f.diasAntes = diasAntes
        } else {
            contexto.insert(Fijo(nombre: n, monto: monto, esIngreso: esIngreso, frecuencia: frecuencia, dias: dias,
                                 recordatorio: recordatorio, diasAntes: diasAntes))
        }
        terminar()
    }

    private func borrar() {
        if let f = fijo { contexto.delete(f) }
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
    Text("").sheet(isPresented: .constant(true)) { NuevoFijoView() }
        .modelContainer(Semilla.contenedorDePrueba())
}
