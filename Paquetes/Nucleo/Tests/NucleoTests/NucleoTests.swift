import Foundation
import Testing
@testable import Nucleo

let cal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Madrid")!; return c }()
func f(_ d: Int, _ h: Int = 12) -> Date { cal.date(from: DateComponents(year: 2026, month: 12, day: d, hour: h))! }

@Test func telefonos() {
    #expect(Agenda.limpio("+34 612 34 56 78") == "+34612345678")
    #expect(Agenda.limpio("(928) 12-34-56") == "928123456")
    #expect(Agenda.limpio("hola") == nil)
    #expect(Agenda.limpio("12") == nil)
    // Nada de códigos ni pausas: solo se marca un número.
    #expect(Agenda.limpio("*21*612345678#") == "21612345678")
    #expect(Agenda.limpio("612345678,,1") == "6123456781")
}

@Test func guardarExigeNombreYTelefono() {
    var a = Agenda()
    #expect([Persona(nombre: " ", telefono: "612345678"), Persona(nombre: "Ana", telefono: "x")].allSatisfy { var b = a; return !b.guardar($0) })
    var p = Persona(nombre: " Ana ", telefono: "612 345 678")
    a.guardar(p)
    #expect(a.personas.first?.nombre == "Ana")
    p.nombre = "Ana María"; a.guardar(p)
    #expect(a.personas.count == 1 && a.personas[0].nombre == "Ana María")
}

@Test func tocaUnaYPorTurno() {
    var a = Agenda()
    #expect(a.toca(f(1), cal) == nil)
    let ana = Persona(nombre: "Ana", telefono: "600000001", cada: 7), luis = Persona(nombre: "Luis", telefono: "600000002", cada: 30)
    a.guardar(ana); a.guardar(luis)
    #expect(a.toca(f(1), cal)?.id == ana.id)
    a.marcar(ana.id, f(1)); a.responder(hablado: true, pendiente: " El examen ")
    #expect(a.persona(ana.id)?.pendiente == "El examen")
    #expect(a.toca(f(1, 20), cal)?.id == luis.id)
    a.saltar(luis.id, f(1, 20))
    #expect(a.toca(f(1, 21), cal) == nil)
    #expect(a.toca(f(2), cal)?.id == luis.id, "al día siguiente vuelve")
    a.marcar(luis.id, f(2)); a.responder(hablado: true)
    #expect(a.toca(f(7), cal) == nil)
    #expect(a.toca(f(8, 0), cal)?.id == ana.id, "cuentan los días, no las horas")
    #expect(a.habladas(ultimos: 28, f(8), cal) == 2)
}

@Test func siNoContestaNoCuenta() {
    var a = Agenda(); let p = Persona(nombre: "Ana", telefono: "600000001"); a.guardar(p)
    a.marcar(p.id, f(1)); #expect(a.marcada?.id == p.id)
    a.responder(hablado: false)
    #expect(a.marcada == nil && a.persona(p.id)?.ultima == nil && a.habladas.isEmpty)
    a.marcar(p.id, f(1)); a.quitar(p.id)
    #expect(a.marcada == nil && a.personas.isEmpty)
}

@Test func guardarYLeer() throws {
    let s = Almacen(carpeta: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
    var a = Agenda(); let p = Persona(nombre: "Ana", telefono: "600000001"); a.guardar(p); a.marcar(p.id, f(3))
    try s.guardar(a); #expect(s.leer() == a)
    try s.borrar(); #expect(s.leer() == Agenda())
}
