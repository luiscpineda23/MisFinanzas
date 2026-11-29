import SwiftUI

extension View {
    /// Tarjeta de DISENO §2: fondo `superficie`, radio 20.
    func tarjeta(radio: CGFloat = 20, padding: CGFloat = 16) -> some View {
        self.padding(padding).background(Color.superficie, in: RoundedRectangle(cornerRadius: radio))
    }
}

/// Botón presionado: escala 0,96 (DISENO §4).
struct EstiloPresion: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// Selector segmentado con el fondo que se desliza (DISENO §2 y §4).
struct Segmentado<T: Hashable>: View {
    let opciones: [(valor: T, titulo: String)]
    @Binding var seleccion: T
    var colorActivo: (T) -> Color = { _ in .texto }
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 4) {
            ForEach(opciones.indices, id: \.self) { i in
                let o = opciones[i]
                let activa = o.valor == seleccion
                Button {
                    withAnimation(.easeInOut(duration: 0.3)) { seleccion = o.valor }
                } label: {
                    Text(o.titulo)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(activa ? colorActivo(o.valor) : Color.textoSecundario)
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .background {
                            if activa {
                                RoundedRectangle(cornerRadius: 11)
                                    .fill(Color.superficie)
                                    .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                                    .matchedGeometryEffect(id: "seleccion", in: ns)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(activa ? .isSelected : [])
            }
        }
        .padding(4)
        .background(Color.superficieSuave, in: RoundedRectangle(cornerRadius: 14))
    }
}

/// Chip de filtro en píldora de 38 pt.
struct Chip: View {
    let titulo: String
    let activo: Bool
    let accion: () -> Void

    var body: some View {
        Button(action: accion) {
            Text(titulo)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(activo ? .white : Color.textoSecundario)
                .padding(.horizontal, 16)
                .frame(minHeight: 38)
                .background(activo ? Color.acento : Color.superficie, in: Capsule())
        }
        .buttonStyle(EstiloPresion())
        .accessibilityAddTraits(activo ? .isSelected : [])
    }
}

/// Barra horizontal apilada (gastos por categoría, capital vs. intereses).
struct BarraApilada: View {
    let partes: [(fraccion: Double, color: Color)]
    var alto: CGFloat = 10

    var body: some View {
        GeometryReader { g in
            let hueco = CGFloat(max(partes.count - 1, 0)) * 2
            HStack(spacing: 2) {
                ForEach(partes.indices, id: \.self) { i in
                    partes[i].color.frame(width: max(0, (g.size.width - hueco) * partes[i].fraccion))
                }
            }
        }
        .frame(height: alto)
        .clipShape(Capsule())
    }
}

/// Colores por posición para categorías (Movimientos.dc.html).
let paletaCategorias: [Color] = ["2F5BFF", "EA580C", "0D9488", "7C3AED", "BE185D", "0369A1", "64748B"].map(Color.init(hex:))

nonisolated extension Color {
    init(hex: String) {
        let v = UInt64(hex, radix: 16) ?? 0
        self.init(red: Double(v >> 16 & 0xFF) / 255, green: Double(v >> 8 & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
}
