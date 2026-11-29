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

    private var monto: Decimal { Decimal(string: digitos) ?? 0 }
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
                Text("Monto").font(.system(size: 13, weight: .medium)).foregroundStyle(Color.textoSecundario)
                Text((esIngreso ? monto : -monto).monedaConSigno(ajustes.first?.monedaBase ?? "COP"))
                    .font(.system(size: 42, weight: .heavy))
                    .foregroundStyle(esIngreso ? Color.ingreso : Color.texto)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .contentTransition(.numericText())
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
                    .background(Color.acento.opacity(monto > 0 ? 1 : 0.4), in: RoundedRectangle(cornerRadius: 18))
            }
            .buttonStyle(EstiloPresion())
            .disabled(monto == 0)
        }
        .foregroundStyle(Color.texto)
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color.superficie)
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(32)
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
        contexto.insert(Movimiento(monto: monto, esIngreso: esIngreso, categoria: categoria, fecha: fecha,
                                   nota: nota.trimmingCharacters(in: .whitespacesAndNewlines)))
        cerrar()
    }
}

#Preview {
    Text("").sheet(isPresented: .constant(true)) { NuevoMovimientoView() }
        .modelContainer(Semilla.contenedorDePrueba())
}
