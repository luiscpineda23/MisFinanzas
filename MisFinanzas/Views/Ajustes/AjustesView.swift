import LocalAuthentication
import SwiftData
import SwiftUI
import UserNotifications

/// Perfil.dc.html (AJU-01 a AJU-07, PER-01, PER-05).
struct AjustesView: View {
    @Environment(\.modelContext) private var contexto
    @Environment(\.dismiss) private var volver
    @Query private var ajustes: [Ajustes]
    @Query private var tipos: [TipoDeuda]
    @State private var aviso: String?

    private let cal = Calendar.current

    var body: some View {
        if let a = ajustes.first {
            contenido(a)
        }
    }

    private func contenido(_ a: Ajustes) -> some View {
        @Bindable var a = a
        let p = PeriodoFinanciero.periodo(de: .now, diaInicio: a.diaInicio, habilAnterior: a.habilAnterior, calendar: cal)
        let nombre = a.nombre.trimmingCharacters(in: .whitespaces)
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    BotonCuadrado(icono: "chevron.left", etiqueta: "Volver") { volver() }
                    Text("Ajustes").font(.system(size: 24, weight: .heavy))
                }

                // AJU-01.
                HStack(spacing: 14) {
                    Text(a.iniciales).font(.system(size: 20, weight: .heavy)).foregroundStyle(Color.acentoTexto)
                        .frame(width: 58, height: 58).background(Color.acentoSuave, in: Circle())
                        .accessibilityHidden(true)
                    CampoFormulario(titulo: "¿Cómo quieres que te llame?") {
                        TextField("Tu nombre", text: $a.nombre).font(.system(size: 15, weight: .bold))
                            .textContentType(.givenName)
                    }
                }
                .tarjeta(radio: 24, padding: 16)
                Text("En el inicio verás: \(Text(nombre.isEmpty ? "Hola" : "Hola, \(nombre)").bold().foregroundStyle(Color.texto))")
                    .font(.system(size: 12, weight: .medium)).foregroundStyle(Color.textoSecundario)
                    .padding(.leading, 6).padding(.top, -6)

                mesFinanciero(a, periodo: p)

                VStack(spacing: 0) {
                    fila {
                        Toggle(etiquetaBiometria, isOn: Binding(get: { a.faceID }, set: { cambiarFaceID(a, $0) }))
                            .tint(Color.exito)
                    }
                    Divider().overlay(Color.superficieSuave)
                    fila {
                        // Fuera de un Form, el Picker de menú no muestra su etiqueta.
                        HStack {
                            Text("Apariencia")
                            Spacer()
                            Picker("Apariencia", selection: $a.apariencia) {
                                Text("Automática").tag(Apariencia.automatica)
                                Text("Claro").tag(Apariencia.claro)
                                Text("Oscuro").tag(Apariencia.oscuro)
                            }
                            .labelsHidden().pickerStyle(.menu).tint(Color.textoSecundario)
                        }
                    }
                    Divider().overlay(Color.superficieSuave)
                    fila {
                        // shortcut: cambiar la base no convierte lo ya guardado (se avisa); convertir todo si se pide.
                        HStack {
                            Text("Moneda")
                            Spacer()
                            Picker("Moneda", selection: $a.monedaBase) {
                                ForEach(TasasDeCambio.monedas, id: \.self) { Text($0) }
                            }
                            .labelsHidden().pickerStyle(.menu).tint(Color.textoSecundario)
                        }
                    }
                    Divider().overlay(Color.superficieSuave)
                    fila {
                        Toggle("Notificaciones", isOn: Binding(get: { a.notificaciones }, set: { cambiarNotificaciones(a, $0) }))
                            .tint(Color.exito)
                    }
                    Divider().overlay(Color.superficieSuave)
                    NavigationLink { TiposDeudaView().espacioBarra() } label: {
                        fila {
                            HStack {
                                Text("Tipos de deuda")
                                Spacer()
                                Text("\(tipos.count)").foregroundStyle(Color.textoSecundario)
                                Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.textoSecundario)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
                .font(.system(size: 14, weight: .semibold))
                .padding(.horizontal, 16).padding(.vertical, 2)
                .background(Color.superficie, in: RoundedRectangle(cornerRadius: 24))
            }
            .foregroundStyle(Color.texto)
            .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.fondo)
        .toolbar(.hidden, for: .navigationBar)
        .alert(aviso ?? "", isPresented: Binding(get: { aviso != nil }, set: { if !$0 { aviso = nil } })) {
            Button("OK", role: .cancel) {}
        }
        // El periodo y los avisos dependen del día de inicio y del día hábil.
        .onChange(of: a.diaInicio) { sincronizar() }
        .onChange(of: a.habilAnterior) { sincronizar() }
        .onChange(of: a.monedaBase) { _, nueva in
            try? contexto.save()
            aviso = "Desde ahora los montos se muestran en \(nueva). Los que ya guardaste no se convierten."
        }
    }

    /// AJU-02: PER-01, PER-03 y PER-05.
    private func mesFinanciero(_ a: Ajustes, periodo p: PeriodoFinanciero.Periodo) -> some View {
        @Bindable var a = a
        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Tu mes financiero").font(.system(size: 16, weight: .heavy))
                Text("Empieza el día en que recibes tu pago principal. Todo el balance se calcula con este periodo.")
                    .font(.system(size: 12, weight: .medium)).foregroundStyle(Color.textoSecundario)
            }
            HStack {
                Text("Inicia el día").font(.system(size: 14, weight: .semibold))
                Spacer()
                HStack(spacing: 4) {
                    botonDia("−", "Día anterior") { a.diaInicio = PeriodoFinanciero.moverDia(a.diaInicio, -1) }
                    Text("\(a.diaInicio)").font(.system(size: 22, weight: .heavy)).foregroundStyle(Color.acentoTexto)
                        .frame(minWidth: 44).contentTransition(.numericText())
                        .accessibilityLabel("Día de inicio \(a.diaInicio)")
                    botonDia("+", "Día siguiente") { a.diaInicio = PeriodoFinanciero.moverDia(a.diaInicio, 1) }
                }
            }
            .padding(.leading, 14).padding(8)
            .background(Color.fondo, in: RoundedRectangle(cornerRadius: 16))

            VStack(alignment: .leading, spacing: 2) {
                Text("Periodo actual").font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.acentoTexto)
                Text(Fechas.rango(p, conAno: true, calendar: cal)).font(.system(size: 17, weight: .heavy))
                Text(PeriodoFinanciero.textoProximo(de: p, hoy: .now, calendar: cal))
                    .font(.system(size: 12, weight: .medium)).foregroundStyle(Color.textoSecundario)
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.acentoSuave, in: RoundedRectangle(cornerRadius: 16))

            Toggle(isOn: $a.habilAnterior.animation()) {
                Text("Si cae en fin de semana o festivo, empezar el día hábil anterior").font(.system(size: 13, weight: .semibold))
            }
            .tint(Color.exito)
        }
        .tarjeta(radio: 24, padding: 16)
    }

    private func botonDia(_ t: String, _ etiqueta: String, accion: @escaping () -> Void) -> some View {
        Button { withAnimation(.snappy) { accion() } } label: {
            Text(t).font(.system(size: 20, weight: .bold))
                .frame(width: 40, height: 40)
                .background(Color.superficie, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(EstiloPresion())
        .accessibilityLabel(etiqueta)
    }

    private func fila(@ViewBuilder _ contenido: () -> some View) -> some View {
        // Toda la fila responde al toque, no solo el texto (el NavigationLink usa estilo plano).
        contenido().frame(minHeight: 48).contentShape(Rectangle())
    }

    private var etiquetaBiometria: String {
        let c = LAContext()
        _ = c.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch c.biometryType {
        case .touchID: return "Desbloqueo con Touch ID"
        case .opticID: return "Desbloqueo con Optic ID"
        default: return "Desbloqueo con Face ID"
        }
    }

    /// AJU-03: solo se activa si el dispositivo puede autenticar (biometría o código).
    private func cambiarFaceID(_ a: Ajustes, _ activar: Bool) {
        if activar && !LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) {
            aviso = "Configura Face ID o un código en este iPhone para poder bloquear la app."
            return
        }
        a.faceID = activar
    }

    /// AJU-06: al activar se pide permiso; al desactivar, `sincronizar` cancela todo lo pendiente.
    private func cambiarNotificaciones(_ a: Ajustes, _ activar: Bool) {
        a.notificaciones = activar
        guard activar else { return sincronizar() }
        Task {
            let centro = UNUserNotificationCenter.current()
            let permitido = (try? await centro.requestAuthorization(options: [.alert, .sound])) ?? false
            if !permitido {
                a.notificaciones = false
                aviso = "Las notificaciones están bloqueadas para MisFinanzas. Actívalas en Ajustes del iPhone."
            }
            sincronizar()
        }
    }

    private func sincronizar() {
        try? contexto.save()
        let c = contexto
        Task { await Notificaciones.sincronizar(c) }
    }
}

/// Tipos de deuda con su uso; los que no tienen deudas se pueden borrar (AJU-07).
struct TiposDeudaView: View {
    @Environment(\.modelContext) private var contexto
    @Environment(\.dismiss) private var volver
    @Query(sort: \TipoDeuda.nombre) private var tipos: [TipoDeuda]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                BotonCuadrado(icono: "chevron.left", etiqueta: "Volver") { volver() }
                Text("Tipos de deuda").font(.system(size: 24, weight: .heavy))
            }
            .padding(.horizontal, 20)
            List {
                Section {
                    ForEach(tipos) { t in
                        HStack(spacing: 12) {
                            InicialTipo(tipo: t)
                            VStack(alignment: .leading, spacing: 0) {
                                Text(t.nombre).font(.system(size: 15, weight: .semibold))
                                Text(t.deudas.isEmpty ? "Sin deudas aún" : t.deudas.count == 1 ? "1 deuda" : "\(t.deudas.count) deudas")
                                    .font(.system(size: 12)).foregroundStyle(Color.textoSecundario)
                            }
                        }
                        .listRowBackground(Color.superficie)
                        .deleteDisabled(!t.deudas.isEmpty)
                    }
                    .onDelete { i in
                        i.map { tipos[$0] }.forEach(contexto.delete)
                        try? contexto.save()
                    }
                } footer: {
                    Text("Desliza para borrar un tipo sin deudas. Los tipos nuevos se crean al registrar una deuda.")
                        .foregroundStyle(Color.textoSecundario)
                }
            }
            .scrollContentBackground(.hidden)
        }
        .foregroundStyle(Color.texto)
        .padding(.top, 8)
        .background(Color.fondo)
        .toolbar(.hidden, for: .navigationBar)
    }
}
