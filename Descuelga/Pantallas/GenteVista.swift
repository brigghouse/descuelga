import Nucleo
import SwiftUI

struct GenteVista: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var ficha: Persona?
    @State private var nueva = false
    @State private var borrar = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(estado.agenda.personas) { p in
                        HStack {
                            Button { nueva = false; ficha = p } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(p.nombre).font(.headline)
                                    Text(Cada.nombre(p.cada)).font(.subheadline).foregroundStyle(Color.suave)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
                            }
                            .buttonStyle(.plain).accessibilityHint("Cambia sus datos")
                            Button { estado.alCerrar = p; cerrar() } label: { Image(systemName: "phone.fill").frame(minWidth: 44, minHeight: 44).contentShape(.rect) }
                                .buttonStyle(.borderless).accessibilityLabel("Llamar a \(p.nombre)")
                        }
                    }
                    .onDelete { i in let ids = i.map { estado.agenda.personas[$0].id }; estado.cambiar { a in ids.forEach { a.quitar($0) } } }
                    Button("Añadir a alguien", systemImage: "plus") { nueva = true; ficha = Persona(nombre: "", telefono: "") }.accessibilityIdentifier("gente.nueva")
                }
                Section("Privacidad") {
                    Text("Sin cuenta, sin anuncios y sin conexión. Descuelga no ve tu agenda, solo el nombre y el número que tú eliges, y los guarda en este iPhone. No sabe si la llamada se contestó: te lo pregunta.")
                    if let u = URL(string: "https://brigghouse.github.io/descuelga/privacidad.html") {
                        Link(destination: u) { Text("Política de privacidad").frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(.rect) }.accessibilityIdentifier("privacidad.enlace")
                    }
                }
                Section {
                    if let u = URL(string: "mailto:ian@brighousesec.com?subject=Descuelga") { Link("Escribirnos", destination: u) }
                    Button("Borrar todo", role: .destructive) { borrar = true }.accessibilityIdentifier("gente.borrar")
                }
            }
            .navigationTitle("Tu gente").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Listo") { cerrar() } } }
            .sheet(item: $ficha) { FichaVista(p: $0, esNueva: nueva) }
            .alert("¿Borrar todo?", isPresented: $borrar) {
                Button("Borrar", role: .destructive) { estado.borrarTodo() }
                Button("Cancelar", role: .cancel) {}
            } message: { Text("Se borran las personas, las notas y el recuento. Tus contactos del iPhone no se tocan.") }
        }
    }
}

enum Cada {
    static let opciones = [7, 14, 30, 90]
    static func nombre(_ d: Int) -> String {
        switch d { case 7: "Cada semana"; case 14: "Cada dos semanas"; case 30: "Cada mes"; case 90: "Cada tres meses"; default: "Cada \(d) días" }
    }
}

struct FichaVista: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State var p: Persona
    let esNueva: Bool
    private var vale: Bool { !p.nombre.trimmingCharacters(in: .whitespaces).isEmpty && telefono != nil }
    private var telefono: (numero: String, extension_: String?)? { Agenda.partes(p.telefono) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button("Elegir de mis contactos", systemImage: "person.crop.circle") { Contacto.compartido.elegir { n, t in if !n.isEmpty { p.nombre = n }; p.telefono = t } }.foregroundStyle(Color.verde).accessibilityIdentifier("ficha.contactos")
                    TextField("Nombre", text: $p.nombre).textContentType(.name).accessibilityIdentifier("ficha.nombre")
                    TextField("Teléfono", text: $p.telefono).textContentType(.telephoneNumber).keyboardType(.phonePad).accessibilityIdentifier("ficha.telefono")
                } footer: {
                    if !p.telefono.isEmpty, telefono == nil { Text("Ese teléfono no vale: escribe solo el número, sin letras ni códigos con * o #.") }
                    else if let e = telefono?.extension_ { Text("La extensión \(e) no se marca sola. Te la recordaremos antes de llamar.") }
                }
                Section {
                    Picker("Hablar", selection: $p.cada) { ForEach(Set(Cada.opciones + [p.cada]).sorted(), id: \.self) { Text(Cada.nombre($0)) } }
                    TextField("Algo para preguntarle", text: $p.pendiente, axis: .vertical)
                }
                if !esNueva, p.dias(.now) != 0 {
                    Section { Button("Hemos hablado hoy") { let x = p; estado.cambiar { $0.guardar(x); $0.hablamos(x.id, .now) }; cerrar() }.foregroundStyle(Color.verde).disabled(!vale).accessibilityIdentifier("ficha.hablamos") }
                    footer: { Text("Si te llamó o os visteis, también cuenta.") }
                }
            }
            .navigationTitle(esNueva ? "Añadir" : p.nombre).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { cerrar() } }
                ToolbarItem(placement: .confirmationAction) { Button("Guardar") { let x = p; estado.cambiar { $0.guardar(x) }; cerrar() }.disabled(!vale).foregroundStyle(vale ? Color.verde : Color.suave.opacity(0.45)).accessibilityIdentifier("ficha.guardar") }
            }
        }
    }
}
