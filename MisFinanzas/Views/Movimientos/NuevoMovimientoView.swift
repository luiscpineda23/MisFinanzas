import SwiftData
import SwiftUI

/// Hoja de NuevoMovimiento.dc.html (MOV-01 a MOV-03).
struct NuevoMovimientoView: View {
    @Environment(\.modelContext) private var contexto
    @Environment(\.dismiss) private var cerrar
    @Query private var ajustes: [Ajustes]

    @State private var esIngreso = false
    @State private var digitos = ""
    @State private var categoria = Movimiento.categoriasGasto[0]
    @State private var fecha = Date.now
    @State private var nota = ""
    /// nil = la moneda base.
    @State private var moneda: String?
    @State private var tasas: TasasDeCambio.Tasas?
    @State private var consultando = false
    @State private var sinTasas = false

    private var monto: Decimal { Decimal(string: digitos) ?? 0 }
    private var base: String { ajustes.first?.monedaBase ?? "COP" }
    private var otra: String? { moneda == base ? nil : moneda }
    /// Cuánto vale 1 de la otra moneda en la base; nil mientras no haya tasas.
    private var tasa: Decimal? { otra.flatMap { tasas?.tasa($0) } }
    private var listo: Bool { monto > 0 && (otra == nil || tasa != nil) }
    private var categorias: [String] { esIngreso ? Movimiento.categoriasIngreso : Movimiento.categoriasGasto }
    private var tinte: (fuerte: Color, suave: Color) { esIngreso ? (.ingreso, .ingresoFondo) : (.gasto, .gastoFondo) }

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Text("Nuevo movimiento").font(.system(size: 20, weight: .heavy))
                Spacer()
                Button { cerrar() } label: {
                    Image(systemName: "xmark").font(.system(size: 15, weight: .bold))
                        .frame(width: 40, height: 40)
                        .background(Color.superficieSuave, in: Circle())
                }
                .accessibilityLabel("Cerrar")
            }

            Segmentado(opciones: [(false, "Gasto"), (true, "Ingreso")], seleccion: $esIngreso) { $0 ? .ingreso : .gasto }
                .onChange(of: esIngreso) { categoria = categorias[0] }

            VStack(spacing: 2) {
                HStack(spacing: 6) {
                    Text("Monto").font(.system(size: 13, weight: .medium)).foregroundStyle(Color.textoSecundario)
                    selectorMoneda
                }
                Text((esIngreso ? monto : -monto).monedaConSigno(otra ?? base))
                    .font(.system(size: 42, weight: .heavy))
                    .foregroundStyle(esIngreso ? Color.ingreso : Color.texto)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .contentTransition(.numericText())
                if otra != nil { conversion }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                ForEach(categorias, id: \.self) { c in
                    Button { categoria = c } label: {
                        Text(c).font(.system(size: 12, weight: .bold))
                            .lineLimit(1).minimumScaleFactor(0.8)
                            .foregroundStyle(c == categoria ? tinte.fuerte : Color.textoSecundario)
                            .frame(maxWidth: .infinity, minHeight: 38)
                            .background(c == categoria ? tinte.suave : Color.fondo, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(EstiloPresion())
                    .accessibilityAddTraits(c == categoria ? .isSelected : [])
                }
            }

            HStack(spacing: 8) {
                campo("Fecha") {
                    DatePicker("Fecha", selection: $fecha, in: ...Date.now, displayedComponents: .date)
                        .labelsHidden()
                        .environment(\.locale, Locale(identifier: "es_CO"))
                }
                campo("Nota") {
                    TextField("Opcional", text: $nota).font(.system(size: 14, weight: .semibold))
                }
            }
            .fixedSize(horizontal: false, vertical: true)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                ForEach(Teclado.teclas, id: \.self) { t in
                    Button { withAnimation(.snappy) { digitos = Teclado.presionar(digitos, t) } } label: {
                        Group {
                            if t == "⌫" { Image(systemName: "delete.left") } else { Text(t) }
                        }
                        .font(.system(size: 20, weight: .bold))
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(Color.fondo, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(EstiloPresion())
                    .accessibilityLabel(t == "⌫" ? "Borrar" : t)
                }
            }

            Button(action: guardar) {
                Text("Guardar movimiento").font(.system(size: 16, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(Color.acento.opacity(listo ? 1 : 0.4), in: RoundedRectangle(cornerRadius: 18))
            }
            .buttonStyle(EstiloPresion())
            .disabled(!listo)
        }
        .foregroundStyle(Color.texto)
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color.superficie)
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(32)
        .task(id: otra) {
            guard otra != nil, tasas == nil else { return }
            consultando = true
            tasas = await TasasDeCambio.obtener(base: base)
            consultando = false
            // MON-04: sin conexión ni caché no se puede convertir; se vuelve a la base.
            if tasas == nil { sinTasas = true; moneda = nil }
        }
        .alert("Sin tasas de cambio", isPresented: $sinTasas) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Conéctate a internet una vez para descargar las tasas. Después funcionan sin conexión.")
        }
    }

    private var selectorMoneda: some View {
        Menu {
            Picker("Moneda", selection: Binding(get: { otra ?? base }, set: { moneda = $0 == base ? nil : $0 })) {
                ForEach(TasasDeCambio.monedas, id: \.self) { Text($0) }
            }
        } label: {
            HStack(spacing: 2) {
                Text(otra ?? base)
                Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold))
            }
            .font(.system(size: 11, weight: .heavy)).foregroundStyle(Color.acentoTexto)
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(Color.acentoSuave, in: Capsule())
        }
        .accessibilityLabel("Moneda \(otra ?? base)")
    }

    /// "≈ $ 200.000 · Tasa del 28 nov · ExchangeRate-API" (MON-02 a MON-04).
    private var conversion: some View {
        Group {
            if let t = tasa, let tasas {
                HStack(spacing: 4) {
                    Text("≈ \(TasasDeCambio.convertir(monto, tasa: t).moneda(base)) · Tasa del \(Fechas.corta(tasas.fecha)) ·")
                    Link("ExchangeRate-API", destination: TasasDeCambio.proveedor).underline()
                }
            } else if consultando {
                Text("Consultando la tasa…")
            } else {
                Text("No hay tasa para \(otra ?? "")")
            }
        }
        .font(.system(size: 12, weight: .medium)).foregroundStyle(Color.textoSecundario)
    }

    private func campo(_ titulo: String, @ViewBuilder contenido: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(titulo).font(.system(size: 11, weight: .semibold)).foregroundStyle(Color.textoSecundario)
            contenido()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 56, maxHeight: .infinity, alignment: .leading)
        .background(Color.fondo, in: RoundedRectangle(cornerRadius: 14))
    }

    private func guardar() {
        let m = Movimiento(monto: monto, esIngreso: esIngreso, categoria: categoria, fecha: fecha,
                           nota: nota.trimmingCharacters(in: .whitespacesAndNewlines))
        // MON-02: se convierte ahora y se guarda la tasa; los totales ya no dependen de tasas futuras.
        if let c = otra, let t = tasa {
            m.monto = TasasDeCambio.convertir(monto, tasa: t)
            m.montoOriginal = monto
            m.monedaOriginal = c
            m.tasaUsada = t
        }
        contexto.insert(m)
        cerrar()
    }
}

#Preview {
    Text("").sheet(isPresented: .constant(true)) { NuevoMovimientoView() }
        .modelContainer(Semilla.contenedorDePrueba())
}
