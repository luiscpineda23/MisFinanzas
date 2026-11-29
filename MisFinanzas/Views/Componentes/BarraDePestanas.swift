import SwiftUI

/// Barra de Main.dc.html: 4 pestañas y el `+` central elevado de 60 pt.
struct BarraDePestanas: View {
    @Binding var seleccion: Pestana
    var nuevo: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            item(.inicio, "Inicio", "house")
            item(.movimientos, "Movimientos", "list.bullet")
            Button(action: nuevo) {
                Image(systemName: "plus")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 60, height: 60)
                    .background(Color.acento, in: RoundedRectangle(cornerRadius: 22))
                    .shadow(color: Color.acento.opacity(0.6), radius: 12, y: 12)
            }
            .accessibilityLabel("Nuevo movimiento")
            .offset(y: -26)
            .frame(maxWidth: .infinity)
            item(.fijos, "Fijos", "calendar")
            item(.deudas, "Deudas", "creditcard")
        }
        .padding(.top, 10)
        .frame(height: 56, alignment: .top)
        .background {
            Color.superficie.opacity(0.94)
                .overlay(alignment: .top) { Color.superficieSuave.frame(height: 1) }
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private func item(_ p: Pestana, _ titulo: String, _ icono: String) -> some View {
        let activa = seleccion == p
        return Button { seleccion = p } label: {
            VStack(spacing: 4) {
                Image(systemName: icono).font(.system(size: 21, weight: activa ? .semibold : .regular))
                    .frame(height: 24)
                Text(titulo).font(.system(size: 11, weight: activa ? .bold : .semibold))
            }
            .foregroundStyle(activa ? Color.acentoTexto : Color.textoSecundario)
            .frame(maxWidth: .infinity, minHeight: 44)
        }
        .accessibilityAddTraits(activa ? .isSelected : [])
    }
}
