import SwiftUI

// Provisional: se construye en su fase de docs/PLAN.md.
struct AjustesView: View {
    @Environment(\.dismiss) private var volver

    var body: some View {
        VStack(alignment: .leading) {
            HStack(spacing: 10) {
                BotonCuadrado(icono: "chevron.left", etiqueta: "Volver") { volver() }
                Text("Ajustes").font(.system(size: 24, weight: .heavy))
            }
            Spacer()
        }
        .foregroundStyle(Color.texto)
        .padding(.horizontal, 20).padding(.top, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.fondo)
        .toolbar(.hidden, for: .navigationBar)
    }
}
