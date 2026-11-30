import Foundation

/// Idioma de la app (AJU-08). Los textos están en Localizable.xcstrings con claves semánticas (`HI_USER`) y se usan
/// con los símbolos que genera Xcode (`Text(.hiUser(name))`); el español es el idioma base.
/// La UI lo recibe con `.environment(\.locale)`; lo que se arma como `String` usa `String(_:locale:)`.
nonisolated enum AppLanguage: String, Codable, CaseIterable {
    case es, en

    var locale: Locale { Locale(identifier: self == .es ? "es_CO" : "en_US") }

    /// Nombre en su propio idioma, como en el selector de idioma de iOS.
    var name: String { self == .es ? "Español" : "English" }

    /// El del sistema si la app lo tiene; si no, español.
    static var system: AppLanguage { Bundle.main.preferredLocalizations.first == "en" ? .en : .es }
}

nonisolated extension Locale {
    var isEnglish: Bool { language.languageCode == .english }
}

nonisolated extension String {
    /// `String(localized:)` en el idioma elegido en la app y no en el del sistema.
    init(_ text: LocalizedStringResource, locale: Locale) {
        var resource = text
        resource.locale = locale
        self.init(localized: resource)
    }

    /// Datos que la app guarda en español (categorías y tipos de deuda predeterminados) en el idioma de `locale`.
    /// Lo que escribió el usuario no tiene clave y queda igual.
    func translated(_ locale: Locale) -> String {
        storedTextKeys[self].map { String($0, locale: locale) } ?? self
    }
}

/// Los textos que se guardan en la base (MOV-02, DEU-08) y su clave en el catálogo.
private nonisolated let storedTextKeys: [String: LocalizedStringResource] = [
    "Comida": .categoryFood, "Transporte": .categoryTransport, "Vivienda": .categoryHousing, "Salud": .categoryHealth,
    "Ocio": .categoryLeisure, "Educación": .categoryEducation, "Servicios": .categoryUtilities, "Otros": .categoryOther,
    "Salario": .categorySalary, "Freelance": .categoryFreelance, "Ventas": .categorySales, "Intereses": .categoryInterest,
    "Regalo": .categoryGift, "Reembolso": .categoryRefund, "Arriendo": .categoryRent,
    "Tarjeta de crédito": .debtTypeCreditCard, "Compra a cuotas": .debtTypeInstallments, "Libre inversión": .debtTypePersonalLoan,
    "Crédito de vehículo": .debtTypeCarLoan, "Crédito de vivienda": .debtTypeMortgage, "Préstamo personal": .debtTypeLoanFromPerson,
    "Otro": .debtTypeOther,
]
