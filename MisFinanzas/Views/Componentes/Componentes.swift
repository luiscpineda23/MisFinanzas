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

/// Campo de formulario de las hojas: título pequeño sobre el contenido, fondo `fondo`.
struct CampoFormulario<Contenido: View>: View {
    let titulo: String
    @ViewBuilder let contenido: Contenido

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(titulo).font(.system(size: 11, weight: .semibold)).foregroundStyle(Color.textoSecundario)
            contenido
        }
        .padding(.horizontal, 14).padding(.vertical, 9)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Color.fondo, in: RoundedRectangle(cornerRadius: 14))
    }
}

/// Monto escrito con el teclado numérico y mostrado con formato de moneda: el campo real es invisible
/// y encima se ve `texto`. Solo dígitos, sin ceros a la izquierda y como máximo 10.
struct CampoMonto: View {
    @Binding var digitos: String
    let texto: String
    var etiqueta = "Monto"
    var fuente = Font.system(size: 15, weight: .bold)
    var color = Color.texto
    var alineacion = Alignment.leading
    @FocusState private var enfocado: Bool

    var body: some View {
        ZStack(alignment: alineacion) {
            Text(texto).font(fuente).foregroundStyle(color)
                .lineLimit(1).minimumScaleFactor(0.5)
                .accessibilityHidden(true)
            TextField("", text: $digitos)
                .keyboardType(.numberPad)
                .focused($enfocado)
                .foregroundStyle(.clear).tint(.clear)
                .multilineTextAlignment(alineacion == .center ? .center : .leading)
                .accessibilityLabel(etiqueta)
                .accessibilityValue(texto)
                .onChange(of: digitos) { _, nuevo in
                    let limpio = String(nuevo.filter(\.isNumber).drop { $0 == "0" }.prefix(Teclado.maxDigitos))
                    if limpio != nuevo { digitos = limpio }
                }
        }
        .contentShape(Rectangle())
        .onTapGesture { enfocado = true }
    }
}

/// Día del mes de 1 a 31 en un menú.
struct SelectorDia: View {
    @Binding var dia: Int

    var body: some View {
        Picker("Día", selection: $dia) {
            ForEach(1...31, id: \.self) { Text("\($0)").tag($0) }
        }
        .pickerStyle(.menu).tint(Color.texto).labelsHidden().padding(.leading, -12)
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
