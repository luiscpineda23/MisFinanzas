import SwiftData
import SwiftUI

nonisolated enum Apariencia: String, Codable, CaseIterable {
    case automatica, claro, oscuro

    var esquema: ColorScheme? {
        switch self {
        case .automatica: nil
        case .claro: .light
        case .oscuro: .dark
        }
    }
}

/// Registro único con las preferencias del usuario (lo crea `Semilla`).
@Model
final class Ajustes {
    var nombre: String = ""
    /// 1 a 28 (PER-01).
    var diaInicio: Int = 1
    var habilAnterior: Bool = false
    var faceID: Bool = false
    var apariencia: Apariencia = Apariencia.automatica
    var monedaBase: String = "COP"
    var notificaciones: Bool = true

    init() {}

    /// Iniciales de las dos primeras palabras del nombre, o "?" (INI-02).
    var iniciales: String {
        let i = nombre.split(separator: " ").prefix(2).compactMap(\.first).map { $0.uppercased() }.joined()
        return i.isEmpty ? "?" : i
    }
}
