/// Teclado numérico de NuevoMovimiento.dc.html (MOV-03).
nonisolated enum Keypad {
    static let keys = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "000", "0", "⌫"]
    static let maxDigits = 10

    /// Aplica una tecla a los dígitos: sin ceros a la izquierda y como máximo 10 dígitos.
    static func press(_ digits: String, _ key: String) -> String {
        if key == "⌫" { return String(digits.dropLast()) }
        let updated = String((digits + key).drop { $0 == "0" })
        return updated.count <= maxDigits ? updated : digits
    }
}
