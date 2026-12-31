import Foundation

public struct Persona: Codable, Hashable, Identifiable, Sendable {
    public let id: UUID
    public var nombre: String
    public var telefono: String
    /// Cada cuántos días apetece hablar.
    public var cada: Int
    public var ultima: Date?
    /// Algo que preguntarle la próxima vez.
    public var pendiente = ""
    public var saltada: Date?
    public init(nombre: String, telefono: String, cada: Int = 14, id: UUID = UUID()) {
        self.id = id; self.nombre = nombre; self.telefono = telefono; self.cada = cada
    }
}

public struct Agenda: Codable, Equatable, Sendable {
    public struct Marcada: Codable, Equatable, Sendable { public let id: UUID, fecha: Date }
    public private(set) var personas: [Persona] = []
    /// Se ha pulsado llamar y falta saber si se habló.
    public private(set) var marcada: Marcada?
    public private(set) var habladas: [Date] = []
    public init() {}

    /// Deja solo cifras y un «+» delante. `nil` si no parece un teléfono.
    public static func limpio(_ t: String) -> String? {
        let cifras = t.compactMap { $0.wholeNumberValue }.map(String.init).joined()
        guard (3...15).contains(cifras.count) else { return nil }
        return (t.trimmingCharacters(in: .whitespaces).hasPrefix("+") ? "+" : "") + cifras
    }

    public func persona(_ id: UUID) -> Persona? { personas.first { $0.id == id } }

    /// Añade o cambia. No hace nada si falta el nombre o el teléfono no vale.
    @discardableResult
    public mutating func guardar(_ p: Persona) -> Bool {
        var p = p
        p.nombre = p.nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !p.nombre.isEmpty, let t = Self.limpio(p.telefono) else { return false }
        p.telefono = t; p.cada = min(max(p.cada, 1), 365)
        if let i = personas.firstIndex(where: { $0.id == p.id }) { personas[i] = p } else { personas.append(p) }
        return true
    }
    public mutating func quitar(_ id: UUID) {
        personas.removeAll { $0.id == id }
        if marcada?.id == id { marcada = nil }
    }

    /// Una sola persona: la que más se pasa de lo que se pidió. Primero, quien no tiene llamada apuntada.
    /// Nadie si a ninguna le toca, o si hoy ya se ha hablado con ella o se ha dicho «Hoy no».
    public func toca(_ ahora: Date, _ c: Calendar = .current) -> Persona? {
        func hoy(_ d: Date?) -> Bool { d.map { c.isDate($0, inSameDayAs: ahora) } ?? false }
        func retraso(_ p: Persona) -> Double {
            guard let u = p.ultima else { return .infinity }
            let dias = c.dateComponents([.day], from: c.startOfDay(for: u), to: c.startOfDay(for: ahora)).day ?? 0
            return Double(dias) / Double(p.cada)
        }
        var mejor: (Persona, Double)?
        for p in personas where !hoy(p.ultima) && !hoy(p.saltada) {
            let r = retraso(p)
            if r >= 1, r > (mejor?.1 ?? 0) { mejor = (p, r) }
        }
        return mejor?.0
    }

    public mutating func saltar(_ id: UUID, _ ahora: Date) { cambiar(id) { $0.saltada = ahora } }
    public mutating func marcar(_ id: UUID, _ ahora: Date) { if persona(id) != nil { marcada = Marcada(id: id, fecha: ahora) } }

    /// Lo que pasó con la última llamada. Si se habló, lo pendiente se cambia por lo nuevo.
    public mutating func responder(hablado: Bool, pendiente: String = "") {
        guard let m = marcada else { return }
        marcada = nil
        guard hablado else { return }
        habladas.append(m.fecha)
        if habladas.count > 3000 { habladas.removeFirst(habladas.count - 3000) }
        cambiar(m.id) { $0.ultima = m.fecha; $0.pendiente = String(pendiente.trimmingCharacters(in: .whitespacesAndNewlines).prefix(300)) }
    }

    public func habladas(ultimos dias: Int, _ ahora: Date, _ c: Calendar = .current) -> Int {
        let d = c.date(byAdding: .day, value: 1 - dias, to: c.startOfDay(for: ahora)) ?? ahora
        return habladas.count { $0 >= d }
    }

    private mutating func cambiar(_ id: UUID, _ f: (inout Persona) -> Void) {
        if let i = personas.firstIndex(where: { $0.id == id }) { f(&personas[i]) }
    }
}
