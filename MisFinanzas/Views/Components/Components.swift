import SwiftUI
import UIKit

extension View {
    /// Tarjeta de DISENO §2: fondo `surface`, radio 20.
    func card(cornerRadius: CGFloat = 20, padding: CGFloat = 16) -> some View {
        self.padding(padding).background(Color.surface, in: RoundedRectangle(cornerRadius: cornerRadius))
    }
}

/// Botón presionado: escala 0,96 (DISENO §4).
/// Tamaño del diseño que crece con Dynamic Type (UX-06).
private struct ScaledFont: ViewModifier {
    @ScaledMetric private var size: CGFloat
    let weight: Font.Weight

    init(_ size: CGFloat, _ weight: Font.Weight) {
        _size = ScaledMetric(wrappedValue: size, relativeTo: .body)
        self.weight = weight
    }

    func body(content: Content) -> some View { content.font(.system(size: size, weight: weight)) }
}

/// Entrada en cascada: sube 14 pt y aparece; con Reducir movimiento solo aparece (UX-02, UX-03).
private struct Entrance: ViewModifier {
    let order: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var visible = false

    func body(content: Content) -> some View {
        content
            .opacity(visible ? 1 : 0)
            .offset(y: visible || reduceMotion ? 0 : 14)
            .onAppear {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.85).delay(Double(order) * 0.06)) { visible = true }
            }
    }
}

extension Animation {
    /// Con Reducir movimiento no hay desplazamientos ni rebotes: el cambio es inmediato (UX-03).
    static func motion(_ animation: Animation) -> Animation? { UIAccessibility.isReduceMotionEnabled ? nil : animation }
}

extension View {
    func scaledFont(_ size: CGFloat, _ weight: Font.Weight = .regular) -> some View { modifier(ScaledFont(size, weight)) }
    func entrance(_ order: Int) -> some View { modifier(Entrance(order: order)) }
}

struct PressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.96 : 1)
            .opacity(configuration.isPressed && reduceMotion ? 0.7 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// Selector segmentado con el fondo que se desliza (DISENO §2 y §4).
struct SegmentedPicker<Value: Hashable>: View {
    let options: [(value: Value, title: LocalizedStringResource)]
    @Binding var selection: Value
    var activeColor: (Value) -> Color = { _ in .text }
    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options.indices, id: \.self) { index in
                let option = options[index]
                let isActive = option.value == selection
                Button {
                    withAnimation(.motion(.easeInOut(duration: 0.3))) { selection = option.value }
                } label: {
                    Text(option.title)
                        .scaledFont(14, .bold)
                        .foregroundStyle(isActive ? activeColor(option.value) : Color.textSecondary)
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .background {
                            if isActive {
                                RoundedRectangle(cornerRadius: 11)
                                    .fill(Color.surface)
                                    .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                                    .matchedGeometryEffect(id: "selection", in: namespace)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isActive ? .isSelected : [])
            }
        }
        .padding(4)
        .background(Color.surfaceSoft, in: RoundedRectangle(cornerRadius: 14))
    }
}

/// Chip de filtro en píldora de 38 pt.
struct Chip: View {
    let title: LocalizedStringResource
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .scaledFont(14, .bold)
                .foregroundStyle(isActive ? .white : Color.textSecondary)
                .padding(.horizontal, 16)
                .frame(minHeight: 38)
                .background(isActive ? Color.brand : Color.surface, in: Capsule())
        }
        .buttonStyle(PressStyle())
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }
}

/// Campo de formulario de las hojas: título pequeño sobre el contenido, fondo `appBackground`.
struct FormField<Content: View>: View {
    let title: LocalizedStringResource
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).scaledFont(11, .semibold).foregroundStyle(Color.textSecondary)
            content
        }
        .padding(.horizontal, 14).padding(.vertical, 9)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Color.appBackground, in: RoundedRectangle(cornerRadius: 14))
    }
}

/// Monto escrito con el teclado numérico y mostrado con formato de moneda: el campo real es invisible
/// y encima se ve `text`. Solo dígitos, sin ceros a la izquierda y como máximo 10.
struct AmountField: View {
    @Binding var digits: String
    let text: String
    var label: LocalizedStringResource = .amount
    var font = Font.system(size: 15, weight: .bold)
    var color = Color.text
    var alignment = Alignment.leading
    @FocusState private var isFocused: Bool

    var body: some View {
        ZStack(alignment: alignment) {
            Text(text).font(font).foregroundStyle(color)
                .lineLimit(1).minimumScaleFactor(0.5)
                .accessibilityHidden(true)
            TextField(text: $digits) { EmptyView() }
                .keyboardType(.numberPad)
                .focused($isFocused)
                .foregroundStyle(.clear).tint(.clear)
                .multilineTextAlignment(alignment == .center ? .center : .leading)
                .accessibilityLabel(Text(label))
                .accessibilityValue(text)
                .onChange(of: digits) { _, newValue in
                    let cleaned = String(newValue.filter(\.isNumber).drop { $0 == "0" }.prefix(Keypad.maxDigits))
                    if cleaned != newValue { digits = cleaned }
                }
        }
        .contentShape(Rectangle())
        .onTapGesture { isFocused = true }
    }
}

/// Día del mes de 1 a 31 en un menú.
struct DayPicker: View {
    @Binding var day: Int

    var body: some View {
        Picker(.day, selection: $day) {
            ForEach(1...31, id: \.self) { Text(verbatim: "\($0)").tag($0) }
        }
        .pickerStyle(.menu).tint(Color.text).labelsHidden().padding(.leading, -12)
    }
}

/// Barra horizontal apilada (gastos por categoría, capital vs. intereses).
struct StackedBar: View {
    let parts: [(fraction: Double, color: Color)]
    var height: CGFloat = 10
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Se llena en 1 s al aparecer (UX-02).
    @State private var isFilled = false

    var body: some View {
        GeometryReader { geometry in
            let gapWidth = CGFloat(max(parts.count - 1, 0)) * 2
            HStack(spacing: 2) {
                ForEach(parts.indices, id: \.self) { index in
                    parts[index].color.frame(width: max(0, (geometry.size.width - gapWidth) * parts[index].fraction * (isFilled ? 1 : 0)))
                }
            }
        }
        .frame(height: height)
        .clipShape(Capsule())
        .onAppear {
            withAnimation(reduceMotion ? nil : .timingCurve(0.2, 0.8, 0.2, 1, duration: 1)) { isFilled = true }
        }
    }
}

/// Colores por posición para categorías (Movimientos.dc.html).
let categoryPalette: [Color] = ["2F5BFF", "EA580C", "0D9488", "7C3AED", "BE185D", "0369A1", "64748B"].map(Color.init(hex:))

nonisolated extension Color {
    init(hex: String) {
        let rgb = UInt64(hex, radix: 16) ?? 0
        self.init(red: Double(rgb >> 16 & 0xFF) / 255, green: Double(rgb >> 8 & 0xFF) / 255, blue: Double(rgb & 0xFF) / 255)
    }
}
