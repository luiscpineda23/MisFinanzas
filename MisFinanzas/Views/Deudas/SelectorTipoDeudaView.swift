import SwiftData
import SwiftUI

/// Hoja "Tipo de deuda" de NuevaDeuda.dc.html (DEU-07).
struct SelectorTipoDeudaView: View {
    @Environment(\.modelContext) private var contexto
    @Environment(\.dismiss) private var cerrar
    @Query(sort: \TipoDeuda.nombre) private var tipos: [TipoDeuda]
    @Binding var seleccion: TipoDeuda?
    @State private var busqueda = ""

    /// Colores para los tipos que crea el usuario.
    private static let paleta = ["B45309", "0F766E", "4338CA", "A21CAF", "047857"]

    var body: some View {
        let q = ResumenDeudas.normalizar(busqueda)
        // Los predeterminados en su orden de DEU-08; los creados por el usuario, después.
        let orden = { (t: TipoDeuda) in TipoDeuda.predeterminados.firstIndex { $0.nombre == t.nombre } ?? Int.max }
        let hits = tipos.filter { q.isEmpty || ResumenDeudas.normalizar($0.nombre).contains(q) }.sorted { orden($0) < orden($1) }
        let secciones: [(String, [TipoDeuda])] = q.isEmpty
            ? [("Más usados", hits.filter { !$0.deudas.isEmpty }.sorted { $0.deudas.count > $1.deudas.count }),
               ("Todos", hits.filter(\.deudas.isEmpty))]
            : [("Resultados", hits)]

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Tipo de deuda").font(.system(size: 19, weight: .heavy))
                Spacer()
                Button("Listo") { cerrar() }.font(.system(size: 15, weight: .bold)).foregroundStyle(Color.acentoTexto)
            }
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(Color.textoSecundario)
                TextField("Buscar o crear un tipo", text: $busqueda).font(.system(size: 15, weight: .medium))
                    .accessibilityLabel("Buscar o crear tipo")
            }
            .padding(.horizontal, 14).frame(minHeight: 46)
            .background(Color.fondo, in: RoundedRectangle(cornerRadius: 14))

            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    if !q.isEmpty && !tipos.contains(where: { ResumenDeudas.normalizar($0.nombre) == q }) {
                        Button(action: crear) {
                            HStack(spacing: 12) {
                                Image(systemName: "plus").font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                                    .frame(width: 34, height: 34).background(Color.acento, in: RoundedRectangle(cornerRadius: 11))
                                Text("Crear tipo “\(busqueda.trimmingCharacters(in: .whitespaces))”")
                                    .font(.system(size: 15, weight: .bold)).foregroundStyle(Color.acentoTexto)
                                Spacer()
                            }
                            .padding(.horizontal, 12).padding(.vertical, 10)
                            .background(Color.acentoSuave, in: RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(EstiloPresion())
                    }
                    ForEach(secciones.filter { !$0.1.isEmpty }, id: \.0) { s in
                        Text(s.0).font(.system(size: 12, weight: .bold)).foregroundStyle(Color.textoSecundario)
                            .padding(.horizontal, 4).padding(.top, 8).padding(.bottom, 2)
                        ForEach(s.1) { fila($0) }
                    }
                }
            }
        }
        .foregroundStyle(Color.texto)
        .padding(.horizontal, 20).padding(.top, 24)
        .background(Color.superficie)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(32)
    }

    private func fila(_ t: TipoDeuda) -> some View {
        let sel = t == seleccion
        let n = t.deudas.count
        return Button {
            seleccion = t
            cerrar()
        } label: {
            HStack(spacing: 12) {
                InicialTipo(tipo: t)
                VStack(alignment: .leading, spacing: 0) {
                    Text(t.nombre).font(.system(size: 15, weight: .semibold))
                    Text(n == 0 ? "Sin deudas aún" : n == 1 ? "1 deuda" : "\(n) deudas")
                        .font(.system(size: 12)).foregroundStyle(Color.textoSecundario)
                }
                Spacer()
                if sel { Image(systemName: "checkmark").font(.system(size: 15, weight: .heavy)).foregroundStyle(Color.acentoTexto) }
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(sel ? Color.acentoSuave : .clear, in: RoundedRectangle(cornerRadius: 14))
            .contentShape(Rectangle())
        }
        .buttonStyle(EstiloPresion())
        .accessibilityAddTraits(sel ? .isSelected : [])
    }

    private func crear() {
        let nombre = busqueda.trimmingCharacters(in: .whitespaces)
        let t = TipoDeuda(nombre: nombre.prefix(1).uppercased() + nombre.dropFirst(),
                          colorHex: Self.paleta[tipos.count % Self.paleta.count])
        contexto.insert(t)
        seleccion = t
        cerrar()
    }
}

/// Cuadro de color con la inicial del tipo.
struct InicialTipo: View {
    let tipo: TipoDeuda?

    var body: some View {
        Text(tipo?.nombre.prefix(1).uppercased() ?? "?")
            .font(.system(size: 14, weight: .heavy)).foregroundStyle(.white)
            .frame(width: 34, height: 34)
            .background(Color(hex: tipo?.colorHex ?? "64748B"), in: RoundedRectangle(cornerRadius: 11))
            .accessibilityHidden(true)
    }
}
