import Foundation
import Nucleo
import Observation
import OSLog
import UIKit

@MainActor @Observable
final class Estado {
    private(set) var agenda: Agenda
    var falloAlGuardar = false
    var noPuedeLlamar = false
    /// Se pregunta al volver, no mientras se marca.
    var preguntar = false
    /// Se ha pulsado llamar en «Tu gente»: se marca cuando esa hoja termina de cerrarse.
    var alCerrar: Persona?
    private(set) var ahora = Date.now
    private let almacen: Almacen

    init() {
        var carpeta = URL.applicationSupportDirectory.appending(path: "Descuelga")
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-limpio") { carpeta = URL.temporaryDirectory.appending(path: UUID().uuidString) }
        #endif
        almacen = Almacen(carpeta: carpeta)
        agenda = almacen.leer()
        #if DEBUG
        if args.contains("-ejemplo") { ponerEjemplo() }
        #endif
        preguntar = agenda.marcada != nil
    }

    var toca: Persona? { agenda.toca(ahora) }
    func volver() { ahora = .now; if agenda.marcada != nil { preguntar = true } }

    func cambiar(_ f: (inout Agenda) -> Void) {
        var a = agenda; f(&a)
        guard a != agenda else { return }
        agenda = a
        do { try almacen.guardar(a) } catch { falloAlGuardar = true }
    }

    func llamarAlCerrar() { if let p = alCerrar { alCerrar = nil; llamar(p) } }
    func llamar(_ p: Persona) {
        guard let n = Agenda.limpio(p.telefono), let u = URL(string: "tel:\(n)") else { noPuedeLlamar = true; return }
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-sinLlamar") { cambiar { $0.marcar(p.id, .now) }; preguntar = true; return }
        #endif
        #if DEBUG
        // El simulador no tiene teléfono: queda escrito a quién se iba a llamar.
        Logger(subsystem: "descuelga", category: "llamada").notice("LLAMA \(u.absoluteString, privacy: .public)")
        #endif
        guard UIApplication.shared.canOpenURL(u) else { noPuedeLlamar = true; return }
        cambiar { $0.marcar(p.id, .now) }
        UIApplication.shared.open(u)
    }
    func borrarTodo() { do { try almacen.borrar(); agenda = Agenda() } catch { falloAlGuardar = true } }

    #if DEBUG
    /// Nombres y teléfonos inventados.
    private func ponerEjemplo() {
        var a = Agenda()
        for (n, t, c, u, p) in [("Marta", "600 000 001", 14, 23, "Cómo le fue la mudanza"), ("Tío Paco", "600 000 002", 30, 12, "La receta del sancocho"), ("Leo", "600 000 003", 7, 5, ""), ("Abuela", "600 000 004", 7, 2, "El resultado del médico")] {
            let x = Persona(nombre: n, telefono: t, cada: c)
            a.guardar(x); a.marcar(x.id, .now.addingTimeInterval(-86_400 * Double(u))); a.responder(hablado: true, pendiente: p)
        }
        agenda = a
    }
    #endif
}
