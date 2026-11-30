import XCTest

/// Recorre las pantallas con los datos de ejemplo (`-sample`) y guarda capturas en el .xcresult.
/// Uso: xcodebuild test -only-testing:MisFinanzasUITests …
@MainActor
final class ScreenshotUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        // Español aunque el simulador esté en otro idioma (los datos de ejemplo toman el del sistema).
        app.launchArguments = ["-sample", "-AppleLanguages", "(es)"]
        app.launch()
        // Permiso de notificaciones (lo pide la sincronización de recordatorios al abrir).
        let permissionAlert = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        if permissionAlert.waitForExistence(timeout: 3) { permissionAlert.buttons.element(boundBy: 1).tap() }
    }

    func testTransactions() {
        app.buttons["Movimientos"].tap()
        capture("movimientos")
        app.buttons["Gastos"].tap()
        capture("movimientos-gastos")
        app.buttons.matching(NSPredicate(format: "label CONTAINS '–'")).firstMatch.tap()
        capture("selector-periodo")
        app.buttons["Año"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Año 2'")).firstMatch.tap()
        capture("movimientos-ano")
    }

    func testNewTransaction() {
        app.buttons["Nuevo movimiento"].tap()
        for key in ["1", "8", "6", "5", "0", "0"] { app.buttons[key].tap() }
        capture("nuevo-movimiento")
        app.buttons["Guardar movimiento"].tap()
        app.buttons["Movimientos"].tap()
        XCTAssertTrue(app.staticTexts["− $ 186.500"].firstMatch.exists || app.staticTexts.containing(NSPredicate(format: "label CONTAINS '186.500'")).count > 0)
    }

    func testFixedItems() {
        app.buttons["Fijos"].tap()
        capture("fijos")
        app.buttons["Marcar como pagado"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Pagado"].waitForExistence(timeout: 2))
        capture("fijos-pagado")
        app.buttons["Ingresos"].tap()
        capture("fijos-ingresos")
        app.buttons["Agregar ingreso fijo"].tap()
        capture("nuevo-fijo-ingreso")
        app.buttons["Gasto fijo"].tap()
        app.buttons["Quincenal"].tap()
        capture("nuevo-fijo-quincenal")
        app.buttons["Cerrar"].tap()
        app.buttons["Gastos"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Internet hogar'")).firstMatch.tap()
        capture("editar-fijo")
    }

    func testDebts() {
        app.buttons["Deudas"].tap()
        capture("deudas")
        app.buttons["Bola de nieve"].tap()
        capture("deudas-bola")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Préstamo del banco'")).firstMatch.tap()
        capture("detalle-deuda")
        app.swipeUp()
        app.buttons["Registrar pago"].tap()
        // El botón del diálogo de confirmación.
        let confirmButtons = app.buttons.matching(NSPredicate(format: "label == 'Registrar pago'"))
        _ = confirmButtons.element(boundBy: 1).waitForExistence(timeout: 2)
        confirmButtons.allElementsBoundByIndex.first { $0.isHittable }!.tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS '8.131.83'")).firstMatch.waitForExistence(timeout: 2))
        app.buttons["Simular abono"].tap()
        capture("plan-de-pago")
        app.buttons["Volver"].tap()
        app.buttons["Volver"].tap()
        app.buttons["Agregar deuda"].tap()
        capture("nueva-deuda")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Tipo de deuda'")).firstMatch.tap()
        app.textFields["Buscar o crear tipo"].tap()
        app.textFields["Buscar o crear tipo"].typeText("vehiculo")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS 'Crédito de vehículo'")).firstMatch.exists)
        capture("selector-tipo")
    }

    func testHome() {
        capture("inicio")
        app.buttons.matching(NSPredicate(format: "label CONTAINS '–'")).firstMatch.tap()
        app.buttons["Año"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Año 2'")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Balance del año"].waitForExistence(timeout: 2))
        capture("inicio-ano")
        app.buttons["Perfil y ajustes"].tap()
        XCTAssertTrue(app.staticTexts["Ajustes"].waitForExistence(timeout: 2))
        app.buttons["Volver"].tap()
        app.buttons["Ver todos"].tap()
        XCTAssertTrue(app.staticTexts["Comprometido este mes"].waitForExistence(timeout: 2))
    }

    /// Usa la red real (open.er-api.com) la primera vez; después, la caché.
    func testTransactionInDollars() {
        app.buttons["Nuevo movimiento"].tap()
        app.buttons["Moneda COP"].tap()
        app.buttons["USD"].tap()
        for key in ["5", "0"] { app.buttons[key].tap() }
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH '≈'")).firstMatch.waitForExistence(timeout: 10))
        capture("nuevo-movimiento-usd")
        app.buttons["Guardar movimiento"].tap()
        app.buttons["Movimientos"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'US$'")).firstMatch.waitForExistence(timeout: 2))
        capture("movimientos-usd")
    }

    func testSettings() {
        app.buttons["Perfil y ajustes"].tap()
        XCTAssertTrue(app.staticTexts["Tu mes financiero"].waitForExistence(timeout: 2))
        capture("ajustes")
        app.buttons["Día siguiente"].tap()
        XCTAssertTrue(app.staticTexts["Día de inicio 21"].exists)
        app.swipeUp()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Tipos de deuda'")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Tarjeta de crédito"].waitForExistence(timeout: 2))
        capture("tipos-deuda")
    }

    /// AJU-08: el idioma cambia al instante, sin reiniciar la app.
    func testLanguage() {
        app.buttons["Perfil y ajustes"].tap()
        app.swipeUp()
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Español'")).firstMatch.tap()
        app.buttons["English"].tap()
        XCTAssertTrue(app.staticTexts["Settings"].waitForExistence(timeout: 2))
        capture("ajustes-en")
        app.buttons["Back"].tap()
        XCTAssertTrue(app.staticTexts["Upcoming payments"].waitForExistence(timeout: 2))
        capture("inicio-en")
        app.buttons["Transactions"].tap()
        XCTAssertTrue(app.staticTexts["Yesterday"].waitForExistence(timeout: 2))
        capture("movimientos-en")
        app.buttons["Fixed"].tap()
        capture("fijos-en")
        app.buttons["Debts"].tap()
        capture("deudas-en")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Préstamo del banco'")).firstMatch.tap()
        capture("detalle-deuda-en")
        app.buttons["Simulate extra payment"].tap()
        capture("plan-de-pago-en")
        app.buttons["Back"].tap()
        app.buttons["Back"].tap()
        app.buttons["Add debt"].tap()
        capture("nueva-deuda-en")
        app.buttons["Close"].tap()
        app.buttons["New transaction"].tap()
        capture("nuevo-movimiento-en")
    }

    private func capture(_ name: String) {
        sleep(1) // deja terminar las animaciones
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
