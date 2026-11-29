import SwiftUI

// Provisional: se construye en su fase de docs/PLAN.md.
struct FijosView: View {
    var body: some View {
        Text("Fijos")
            .font(.system(size: 26, weight: .heavy))
            .foregroundStyle(Color.texto)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.fondo)
    }
}
