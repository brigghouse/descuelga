import Foundation

/// Guarda la agenda en un fichero de la app, entero y de una vez.
public struct Almacen: Sendable {
    public let carpeta: URL
    public init(carpeta: URL) { self.carpeta = carpeta }
    private var fichero: URL { carpeta.appendingPathComponent("agenda.json") }

    public func leer() -> Agenda {
        guard FileManager.default.fileExists(atPath: fichero.path) else { return Agenda() }
        if let d = try? Data(contentsOf: fichero), let r = try? JSONDecoder().decode(Agenda.self, from: d) { return r }
        // Ilegible: se aparta en vez de pisarlo, por si se puede recuperar.
        let copia = carpeta.appendingPathComponent("agenda-ilegible.json")
        try? FileManager.default.removeItem(at: copia)
        try? FileManager.default.moveItem(at: fichero, to: copia)
        return Agenda()
    }
    public func guardar(_ r: Agenda) throws {
        try FileManager.default.createDirectory(at: carpeta, withIntermediateDirectories: true)
        try JSONEncoder().encode(r).write(to: fichero, options: .atomic)
    }
    public func borrar() throws {
        if FileManager.default.fileExists(atPath: carpeta.path) { try FileManager.default.removeItem(at: carpeta) }
    }
}
