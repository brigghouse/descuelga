import XCTest

@MainActor
final class RecorridoUITests: XCTestCase {
    override func setUp() async throws { continueAfterFailure = false }
    private func lanzar(_ extra: String...) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-limpio", "-sinLlamar", "-AppleLanguages", "(es)", "-AppleLocale", "es_ES"] + extra
        app.launch(); return app
    }
    private func foto(_ n: String) { let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = n; a.lifetime = .keepAlways; add(a) }
    private func que(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }
    private func toca(_ app: XCUIApplication, _ id: String) { let e = que(app, id); XCTAssertTrue(e.waitForExistence(timeout: 30), "No sale \(id)"); e.tap() }

    func testAnadirYLlamar() {
        let app = lanzar()
        toca(app, "vacia.nueva")
        let n = app.textFields["ficha.nombre"]; XCTAssertTrue(n.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["ficha.guardar"].firstMatch.isEnabled, "Guardar sin datos")
        n.tap(); n.typeText("Ana"); let t = app.textFields["ficha.telefono"]; t.tap(); t.typeText("600000009"); foto("ficha")
        toca(app, "ficha.guardar")
        XCTAssertTrue(app.staticTexts["Ana"].waitForExistence(timeout: 10)); foto("primera")
        toca(app, "hoy.llamar"); XCTAssertTrue(que(app, "tras.si").waitForExistence(timeout: 10)); sleep(1); foto("tras")
        toca(app, "tras.si"); sleep(1); foto("tras nota"); toca(app, "tras.guardar")
        XCTAssertTrue(que(app, "hoy.nadie").waitForExistence(timeout: 10)); foto("nadie")
    }
    func testHoyNoYNoContesto() {
        let app = lanzar("-ejemplo")
        XCTAssertTrue(app.staticTexts["Marta"].waitForExistence(timeout: 30)); foto("hoy")
        toca(app, "hoy.llamar"); toca(app, "tras.no")
        XCTAssertTrue(app.staticTexts["Marta"].waitForExistence(timeout: 10), "Si no contestó, sigue tocando")
        toca(app, "hoy.no"); XCTAssertTrue(que(app, "hoy.nadie").waitForExistence(timeout: 10))
        toca(app, "hoy.gente"); sleep(1); foto("gente")
    }
    /// En plena llamada se puede volver a mirar la nota, y se pregunta otra vez después.
    func testVolverEnPlenaLlamada() {
        let app = lanzar("-ejemplo")
        toca(app, "hoy.llamar"); XCTAssertTrue(que(app, "tras.luego").waitForExistence(timeout: 10)); sleep(1); foto("en plena llamada")
        toca(app, "tras.luego"); XCTAssertTrue(que(app, "tras.luego").waitForNonExistence(timeout: 10))
        XCUIDevice.shared.press(.home); sleep(2); app.activate()
        XCTAssertTrue(que(app, "tras.si").waitForExistence(timeout: 15), "No vuelve a preguntar")
    }
    func testHablamosSinLlamar() {
        let app = lanzar("-ejemplo")
        toca(app, "hoy.gente"); XCTAssertTrue(app.collectionViews.staticTexts["Marta"].firstMatch.waitForExistence(timeout: 10)); app.collectionViews.staticTexts["Marta"].firstMatch.tap()
        toca(app, "ficha.hablamos"); XCTAssertTrue(app.buttons["Listo"].waitForExistence(timeout: 10)); app.buttons["Listo"].tap()
        XCTAssertTrue(que(app, "hoy.nadie").waitForExistence(timeout: 10))
    }
    /// El selector del iPhone se abre sin pedir permiso.
    func testContactosSinPermiso() {
        let app = lanzar()
        toca(app, "vacia.nueva"); XCTAssertTrue(que(app, "ficha.contactos").waitForExistence(timeout: 10)); sleep(1); foto("ficha vacia")
        toca(app, "ficha.contactos"); sleep(12); foto("contactos")
        XCTAssertFalse(XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch.exists)
    }
    func testOscuroGrandeYPorQue() {
        let app = lanzar("-ejemplo", "-oscuro"); XCTAssertTrue(que(app, "hoy.llamar").waitForExistence(timeout: 30)); foto("oscuro")
        toca(app, "hoy.porque"); sleep(1); foto("por que"); app.terminate()
        let g = lanzar("-ejemplo", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"); XCTAssertTrue(que(g, "hoy.llamar").waitForExistence(timeout: 30)); foto("grande")
    }
    /// Las capturas de la ficha. Solo las hace el flujo `capturas`.
    func testTienda() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["CAPTURAS_TIENDA"] == "1")
        let app = lanzar("-ejemplo")
        XCTAssertTrue(que(app, "hoy.llamar").waitForExistence(timeout: 60)); foto("tienda-1-hoy")
        toca(app, "hoy.gente"); sleep(1); foto("tienda-3-gente"); app.buttons["Listo"].tap()
        toca(app, "hoy.porque"); sleep(1); foto("tienda-4-porque"); app.buttons["Listo"].tap()
        toca(app, "hoy.llamar"); toca(app, "tras.si"); let n = que(app, "tras.nota"); XCTAssertTrue(n.waitForExistence(timeout: 10)); n.tap()
        // El simulador nuevo enseña antes un consejo sobre el teclado.
        for t in ["Continue", "Continuar"] where app.buttons[t].waitForExistence(timeout: 4) { app.buttons[t].tap() }
        n.typeText("Si ya tiene fecha para la boda"); sleep(2); foto("tienda-2-nota")
    }
}
