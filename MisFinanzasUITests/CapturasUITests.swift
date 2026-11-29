import XCTest

/// Recorre las pantallas con los datos de ejemplo (`-ejemplo`) y guarda capturas en el .xcresult.
/// Uso: xcodebuild test -only-testing:MisFinanzasUITests …
final class CapturasUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-ejemplo"]
        app.launch()
        // Permiso de notificaciones (lo pide la sincronización de recordatorios al abrir).
        let alerta = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        if alerta.waitForExistence(timeout: 3) { alerta.buttons.element(boundBy: 1).tap() }
    }

    func testMovimientos() {
        app.buttons["Movimientos"].tap()
        captura("movimientos")
        app.buttons["Gastos"].tap()
        captura("movimientos-gastos")
        app.buttons.matching(NSPredicate(format: "label CONTAINS '–'")).firstMatch.tap()
        captura("selector-periodo")
        app.buttons["Año"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Año 2'")).firstMatch.tap()
        captura("movimientos-ano")
    }

    func testNuevoMovimiento() {
        app.buttons["Nuevo movimiento"].tap()
        for t in ["1", "8", "6", "5", "0", "0"] { app.buttons[t].tap() }
        captura("nuevo-movimiento")
        app.buttons["Guardar movimiento"].tap()
        app.buttons["Movimientos"].tap()
        XCTAssertTrue(app.staticTexts["− $ 186.500"].firstMatch.exists || app.staticTexts.containing(NSPredicate(format: "label CONTAINS '186.500'")).count > 0)
    }

    func testFijos() {
        app.buttons["Fijos"].tap()
        captura("fijos")
        app.buttons["Marcar como pagado"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Pagado"].waitForExistence(timeout: 2))
        captura("fijos-pagado")
        app.buttons["Ingresos"].tap()
        captura("fijos-ingresos")
        app.buttons["Agregar ingreso fijo"].tap()
        captura("nuevo-fijo-ingreso")
        app.buttons["Gasto fijo"].tap()
        app.buttons["Quincenal"].tap()
        captura("nuevo-fijo-quincenal")
        app.buttons["Cerrar"].tap()
        app.buttons["Gastos"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Internet hogar'")).firstMatch.tap()
        captura("editar-fijo")
    }

    func testDeudas() {
        app.buttons["Deudas"].tap()
        captura("deudas")
        app.buttons["Bola de nieve"].tap()
        captura("deudas-bola")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Préstamo del banco'")).firstMatch.tap()
        captura("detalle-deuda")
        app.swipeUp()
        app.buttons["Registrar pago"].tap()
        // El botón del diálogo de confirmación.
        let confirmar = app.buttons.matching(NSPredicate(format: "label == 'Registrar pago'"))
        _ = confirmar.element(boundBy: 1).waitForExistence(timeout: 2)
        confirmar.allElementsBoundByIndex.first { $0.isHittable }!.tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS '8.131.83'")).firstMatch.waitForExistence(timeout: 2))
        app.buttons["Simular abono"].tap()
        captura("plan-de-pago")
        app.buttons["Volver"].tap()
        app.buttons["Volver"].tap()
        app.buttons["Agregar deuda"].tap()
        captura("nueva-deuda")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Tipo de deuda'")).firstMatch.tap()
        app.textFields["Buscar o crear tipo"].tap()
        app.textFields["Buscar o crear tipo"].typeText("vehiculo")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS 'Crédito de vehículo'")).firstMatch.exists)
        captura("selector-tipo")
    }

    func testInicio() {
        captura("inicio")
        app.buttons.matching(NSPredicate(format: "label CONTAINS '–'")).firstMatch.tap()
        app.buttons["Año"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Año 2'")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Balance del año"].waitForExistence(timeout: 2))
        captura("inicio-ano")
        app.buttons["Perfil y ajustes"].tap()
        XCTAssertTrue(app.staticTexts["Ajustes"].waitForExistence(timeout: 2))
        app.buttons["Volver"].tap()
        app.buttons["Ver todos"].tap()
        XCTAssertTrue(app.staticTexts["Comprometido este mes"].waitForExistence(timeout: 2))
    }

    /// Usa la red real (open.er-api.com) la primera vez; después, la caché.
    func testMovimientoEnDolares() {
        app.buttons["Nuevo movimiento"].tap()
        app.buttons["Moneda COP"].tap()
        app.buttons["USD"].tap()
        for t in ["5", "0"] { app.buttons[t].tap() }
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH '≈'")).firstMatch.waitForExistence(timeout: 10))
        captura("nuevo-movimiento-usd")
        app.buttons["Guardar movimiento"].tap()
        app.buttons["Movimientos"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'US$'")).firstMatch.waitForExistence(timeout: 2))
        captura("movimientos-usd")
    }

    func testAjustes() {
        app.buttons["Perfil y ajustes"].tap()
        XCTAssertTrue(app.staticTexts["Tu mes financiero"].waitForExistence(timeout: 2))
        captura("ajustes")
        app.buttons["Día siguiente"].tap()
        XCTAssertTrue(app.staticTexts["Día de inicio 21"].exists)
        app.swipeUp()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Tipos de deuda'")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Tarjeta de crédito"].waitForExistence(timeout: 2))
        captura("tipos-deuda")
    }

    private func captura(_ nombre: String) {
        sleep(1) // deja terminar las animaciones
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = nombre
        a.lifetime = .keepAlways
        add(a)
    }
}
