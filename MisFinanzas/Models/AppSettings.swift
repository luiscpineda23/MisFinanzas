import SwiftData
import SwiftUI

nonisolated enum Appearance: String, Codable, CaseIterable {
    case automatic, light, dark

    var colorScheme: ColorScheme? {
        switch self {
        case .automatic: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

/// Registro único con las preferencias del usuario (lo crea `SeedData`).
@Model
final class AppSettings {
    var name: String = ""
    /// 1 a 28 (PER-01).
    var startDay: Int = 1
    var usePreviousBusinessDay: Bool = false
    var faceID: Bool = false
    var appearance: Appearance = Appearance.automatic
    var baseCurrency: String = "COP"
    /// nil en bases creadas antes de AJU-08: SwiftData no rellena el valor por defecto de un enum nuevo
    /// en registros existentes (y la app era solo en español). Leer con `appLanguage`.
    var language: AppLanguage?
    var notificationsEnabled: Bool = true

    init() {}

    var appLanguage: AppLanguage { language ?? .es }

    /// Iniciales de las dos primeras palabras del nombre, o "?" (INI-02).
    var initials: String {
        let letters = name.split(separator: " ").prefix(2).compactMap(\.first).map { $0.uppercased() }.joined()
        return letters.isEmpty ? "?" : letters
    }
}
