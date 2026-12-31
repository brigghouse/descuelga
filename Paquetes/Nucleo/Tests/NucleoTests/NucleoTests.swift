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
    #expect(Agenda.limpio("(+34) 612 34 56 78") == "+34612345678")
    #expect(Agenda.limpio("\u{202A}+34 612\u{A0}34 56 78\u{202C}") == "+34612345678", "copiado de Contactos")
    #expect(Agenda.limpio("+44 (0)20 7946 0018") == "+442079460018")
    #expect(Agenda.limpio("0034 612-34-56-78") == "0034612345678")
    #expect(Agenda.limpio("+1 (555) 010-9999") == "+15550109999")
    #expect(Agenda.limpio("1234567890123456") == nil)
    // Quitar lo raro daría el número de otra persona: mejor que no valga.
    for x in ["*21*612345678#", "*#06#", "800 FLORES", "800 PIZZA", "612 (Pepe)", "Pepe 612345678", "", "+", ",12"] { #expect(Agenda.limpio(x) == nil, "\(x)") }
}

/// La extensión no se marca pegada al número.
@Test func extensiones() {
    for x in ["928 123 456 ext. 12", "928123456,,12", "928123456;12", "928123456 x12", "928 123 456 Extensión 12", "928123456p12"] {
        let r = Agenda.partes(x); #expect(r?.numero == "928123456" && r?.extension_ == "12", "\(x)")
    }
    #expect(Agenda.partes("928123456,")?.extension_ == nil)
    var a = Agenda(); a.guardar(Persona(nombre: "Taller", telefono: "928 123 456,12"))
    #expect(a.personas[0].telefono == "928123456 ext. 12")
    a.guardar(a.personas[0]); #expect(a.personas[0].telefono == "928123456 ext. 12", "guardar otra vez no la cambia")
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
    #expect(a.toca(f(1, 20), cal) == nil, "una al día")
    #expect(a.toca(f(2), cal)?.id == luis.id)
    a.saltar(luis.id, f(2))
    #expect(a.toca(f(2, 21), cal) == nil)
    #expect(a.toca(f(3), cal)?.id == luis.id, "al día siguiente vuelve")
    a.marcar(luis.id, f(2)); a.responder(hablado: true)
    #expect(a.toca(f(7), cal) == nil)
    #expect(a.toca(f(8, 0), cal)?.id == ana.id, "cuentan los días, no las horas")
    #expect(a.habladas(ultimos: 28, f(8), cal) == 2)
}

/// Decir «Hoy no» siempre a la misma no deja a las demás sin su día.
@Test func hoyNoRota() {
    var a = Agenda(); let g = ["Ana", "Luis", "Eva"].map { Persona(nombre: $0, telefono: "600000001") }; g.forEach { a.guardar($0) }
    var salen: [String] = []
    for d in 1...6 { let p = a.toca(f(d), cal)!; salen.append(p.nombre); a.saltar(p.id, f(d)) }
    #expect(salen == ["Ana", "Luis", "Eva", "Ana", "Luis", "Eva"])
}

/// El 29 de marzo tiene 23 horas y el 25 de octubre 25: cuentan los días del calendario.
@Test func cambioDeHoraYZona() {
    func g(_ mes: Int, _ d: Int, _ h: Int) -> Date { cal.date(from: DateComponents(year: 2026, month: mes, day: d, hour: h))! }
    for (mes, d) in [(3, 25), (10, 21)] {
        var p = Persona(nombre: "Ana", telefono: "600000001", cada: 7); p.ultima = g(mes, d, 23)
        var a = Agenda(); a.guardar(p)
        #expect(a.toca(g(mes, d + 6, 23), cal) == nil && a.toca(g(mes, d + 7, 0), cal) != nil)
        #expect(p.dias(g(mes, d + 7, 0), cal) == 7)
    }
    var p = Persona(nombre: "Ana", telefono: "600000001"); p.ultima = f(31, 1)
    var canarias = cal; canarias.timeZone = TimeZone(identifier: "America/New_York")!
    #expect(p.dias(f(31, 0), canarias) == 0, "al viajar hacia el oeste no salen días negativos")
    p.ultima = f(31).addingTimeInterval(86_400 * 400)
    var a = Agenda(); a.guardar(p)
    #expect(p.dias(f(31), cal) == nil && a.toca(f(31), cal) != nil, "un reloj mal puesto no la esconde un año")
}

@Test func volverMuchoDespuesCuentaElDiaDeLaLlamada() {
    var a = Agenda(); let p = Persona(nombre: "Ana", telefono: "600000001", cada: 7); a.guardar(p)
    a.marcar(p.id, f(3, 23)); a.responder(hablado: true)
    #expect(a.persona(p.id)?.dias(f(6), cal) == 3)
    #expect(a.toca(f(9), cal) == nil && a.toca(f(10), cal) != nil)
}

@Test func hablamosSinLlamar() {
    var a = Agenda(); var p = Persona(nombre: "Ana", telefono: "600000001", cada: 7); p.pendiente = "La mudanza"; a.guardar(p)
    a.hablamos(p.id, f(1), cal); a.hablamos(p.id, f(1, 20), cal)
    #expect(a.habladas == [f(1)] && a.persona(p.id)?.ultima == f(1) && a.persona(p.id)?.pendiente == "La mudanza")
    #expect(a.toca(f(1, 21), cal) == nil && a.toca(f(8), cal) != nil)
}

/// Un dato raro no borra lo demás, y un fichero que no se entiende se aparta.
@Test func datosCorruptos() throws {
    let s = Almacen(carpeta: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
    try s.guardar(Agenda())
    let fichero = s.carpeta.appendingPathComponent("agenda.json"), copia = s.carpeta.appendingPathComponent("agenda-ilegible.json"), id = UUID()
    try Data(#"{"personas":[{"id":"\#(id)","nombre":"Ana","telefono":"600000001","cada":0},{"nombre":"sin id"},5,{"id":"\#(id)","nombre":"Repe","telefono":"600000002"}],"marcada":{"id":"\#(UUID())","fecha":1},"habladas":[1,"x"]}"#.utf8).write(to: fichero)
    let a = s.leer()
    #expect(a.personas.map(\.nombre) == ["Ana"] && a.personas[0].cada == 1 && a.marcada == nil && a.habladas.count == 1)
    for malo in ["", "{", "{}", "[]"] {
        try Data(malo.utf8).write(to: fichero)
        #expect(s.leer() == Agenda()); #expect(try Data(contentsOf: copia) == Data(malo.utf8))
    }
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
