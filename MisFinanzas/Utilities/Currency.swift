import Foundation

nonisolated extension Decimal {
    /// `$ 2.450.000` para COP; el locale es_CO se mantiene con cualquier moneda base.
    func currency(_ code: String = "COP") -> String {
        formatted(.currency(code: code).locale(Locale(identifier: "es_CO")))
    }

    /// `+ $ 520.000` / `− $ 186.500`: el diseño usa signo tipográfico y espacio, no el `-$` nativo.
    func signedCurrency(_ code: String = "COP") -> String {
        (self < 0 ? "− " : "+ ") + magnitude.currency(code)
    }
}
