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

    private func captura(_ nombre: String) {
        sleep(1) // deja terminar las animaciones
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = nombre
        a.lifetime = .keepAlways
        add(a)
    }
}
