/// Teclado numérico de NuevoMovimiento.dc.html (MOV-03).
nonisolated enum Teclado {
    static let teclas = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "000", "0", "⌫"]
    static let maxDigitos = 10

    /// Aplica una tecla a los dígitos: sin ceros a la izquierda y como máximo 10 dígitos.
    static func presionar(_ digitos: String, _ tecla: String) -> String {
        if tecla == "⌫" { return String(digitos.dropLast()) }
        let nuevo = String((digitos + tecla).drop { $0 == "0" })
        return nuevo.count <= maxDigitos ? nuevo : digitos
    }
}
