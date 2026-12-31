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
    public init(from d: any Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        nombre = try c.decode(String.self, forKey: .nombre)
        telefono = try c.decode(String.self, forKey: .telefono)
        cada = min(max((try? c.decode(Int.self, forKey: .cada)) ?? 14, 1), 365)
        ultima = try? c.decode(Date.self, forKey: .ultima)
        pendiente = (try? c.decode(String.self, forKey: .pendiente)) ?? ""
        saltada = try? c.decode(Date.self, forKey: .saltada)
    }

    /// Días desde la última vez, contados por el calendario. `nil` si no la hay o si la fecha es de más allá de mañana (reloj mal puesto).
    public func dias(_ ahora: Date, _ c: Calendar = .current) -> Int? {
        guard let u = ultima, let d = c.dateComponents([.day], from: c.startOfDay(for: u), to: c.startOfDay(for: ahora)).day, d >= -1 else { return nil }
        return max(d, 0)
    }
}

/// Un elemento estropeado se salta y no se lleva por delante a los demás.
private struct Quiza<T: Decodable>: Decodable {
    let valor: T?
    init(from d: any Decoder) throws { valor = try? T(from: d) }
}

public struct Agenda: Codable, Equatable, Sendable {
    public struct Marcada: Codable, Equatable, Sendable { public let id: UUID, fecha: Date }
    public private(set) var personas: [Persona] = []
    /// Se ha pulsado llamar y falta saber si se habló.
    public private(set) var marcada: Marcada?
    public private(set) var habladas: [Date] = []
    public init() {}
    public init(from d: any Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        // Sin personas no es una agenda: que se aparte el fichero.
        var vistas = Set<UUID>()
        personas = try c.decode([Quiza<Persona>].self, forKey: .personas).compactMap(\.valor).filter { vistas.insert($0.id).inserted }
        marcada = (try? c.decode(Marcada.self, forKey: .marcada)).flatMap { vistas.contains($0.id) ? $0 : nil }
        habladas = ((try? c.decode([Quiza<Date>].self, forKey: .habladas)) ?? []).compactMap(\.valor)
    }

    /// El número que se marca y, aparte, la extensión. `nil` si no parece un teléfono.
    /// Los códigos con * o # y las letras no valen: quitarlos daría el número de otra persona.
    public static func partes(_ t: String) -> (numero: String, extension_: String?)? {
        // Al copiar de Contactos vienen marcas invisibles de dirección.
        var s = String(String.UnicodeScalarView(t.unicodeScalars.filter { $0.properties.generalCategory != .format })).lowercased().replacingOccurrences(of: "＋", with: "+")
        var ext: String?
        if let r = s.range(of: #"\s*([,;]|(extensión|extension|ext|x|p|w)(?=[.:\s]*\d))"#, options: .regularExpression) {
            let cola = s[r.upperBound...].compactMap(\.wholeNumberValue).map(String.init).joined()
            if !cola.isEmpty { ext = String(cola.prefix(8)) }
            s = String(s[..<r.lowerBound])
        }
        guard !s.contains(where: { $0.isLetter || $0 == "*" || $0 == "#" }) else { return nil }
        let mas = s.first { $0 == "+" || $0.wholeNumberValue != nil } == "+"
        // «+44 (0)20…»: ese cero solo se marca desde dentro del país.
        if mas { s = s.replacingOccurrences(of: "(0)", with: "") }
        let cifras = s.compactMap(\.wholeNumberValue).map(String.init).joined()
        guard (3...15).contains(cifras.count) else { return nil }
        return ((mas ? "+" : "") + cifras, ext)
    }
    public static func limpio(_ t: String) -> String? { partes(t)?.numero }

    public func persona(_ id: UUID) -> Persona? { personas.first { $0.id == id } }

    /// Añade o cambia. No hace nada si falta el nombre o el teléfono no vale.
    @discardableResult
    public mutating func guardar(_ p: Persona) -> Bool {
        var p = p
        p.nombre = p.nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !p.nombre.isEmpty, let t = Self.partes(p.telefono) else { return false }
        p.telefono = t.numero + (t.extension_.map { " ext. \($0)" } ?? ""); p.pendiente = Self.nota(p.pendiente); p.cada = min(max(p.cada, 1), 365)
        if let i = personas.firstIndex(where: { $0.id == p.id }) { personas[i] = p } else { personas.append(p) }
        return true
    }
    public mutating func quitar(_ id: UUID) {
        personas.removeAll { $0.id == id }
        if marcada?.id == id { marcada = nil }
    }

    /// Una sola persona al día: si hoy ya se ha hablado con alguien o se ha dicho «Hoy no», nadie más.
    /// La que más se pasa de lo que se pidió, y antes que ninguna quien no tiene llamada apuntada.
    /// A quien se le dijo «Hoy no» se le pone detrás de las demás, para que no tape a nadie día tras día.
    public func toca(_ ahora: Date, _ c: Calendar = .current) -> Persona? {
        func hoy(_ d: Date) -> Bool { c.isDate(d, inSameDayAs: ahora) }
        guard !habladas.contains(where: hoy), !personas.contains(where: { [$0.ultima, $0.saltada].compactMap(\.self).contains(where: hoy) }) else { return nil }
        var mejor: (p: Persona, saltada: Date, retraso: Double)?
        for p in personas {
            let r = p.dias(ahora, c).map { Double($0) / Double(max(p.cada, 1)) } ?? .infinity
            guard r >= 1 else { continue }
            // Solo cuentan los «Hoy no» de después de la última vez, y no los de un reloj adelantado.
            let s = p.saltada.flatMap { $0 > (p.ultima ?? .distantPast) && $0 < ahora ? c.startOfDay(for: $0) : nil } ?? .distantPast
            if let m = mejor, (m.saltada, -m.retraso) <= (s, -r) { continue }
            mejor = (p, s, r)
        }
        return mejor?.p
    }

    public mutating func saltar(_ id: UUID, _ ahora: Date) { cambiar(id) { $0.saltada = ahora } }
    public mutating func marcar(_ id: UUID, _ ahora: Date) { if persona(id) != nil { marcada = Marcada(id: id, fecha: ahora) } }

    /// Lo que pasó con la última llamada. Si se habló, lo pendiente se cambia por lo nuevo.
    public mutating func responder(hablado: Bool, pendiente: String = "") {
        guard let m = marcada else { return }
        marcada = nil
        guard hablado else { return }
        apuntar(m.fecha)
        cambiar(m.id) { $0.ultima = m.fecha; $0.pendiente = Self.nota(pendiente) }
    }

    /// Hablaron sin pasar por la app: llamó la otra persona, o se vieron. Lo pendiente no se toca. Una vez al día por persona.
    public mutating func hablamos(_ id: UUID, _ ahora: Date, _ c: Calendar = .current) {
        guard let p = persona(id), !(p.ultima.map { c.isDate($0, inSameDayAs: ahora) } ?? false) else { return }
        apuntar(ahora)
        cambiar(id) { $0.ultima = ahora }
    }
    private mutating func apuntar(_ d: Date) {
        habladas.append(d)
        if habladas.count > 3000 { habladas.removeFirst(habladas.count - 3000) }
    }
    private static func nota(_ x: String) -> String { String(x.trimmingCharacters(in: .whitespacesAndNewlines).prefix(300)) }

    public func habladas(ultimos dias: Int, _ ahora: Date, _ c: Calendar = .current) -> Int {
        let d = c.date(byAdding: .day, value: 1 - dias, to: c.startOfDay(for: ahora)) ?? ahora
        return habladas.count { $0 >= d }
    }

    private mutating func cambiar(_ id: UUID, _ f: (inout Persona) -> Void) {
        if let i = personas.firstIndex(where: { $0.id == id }) { f(&personas[i]) }
    }
}
