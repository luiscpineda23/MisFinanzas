import SwiftUI

struct ContentView: View {
    var body: some View {
        Text(Decimal(2_450_000).moneda())
            .foregroundStyle(Color.texto)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.fondo)
    }
}

#Preview {
    ContentView()
}
