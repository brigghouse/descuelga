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
                            Button("Llamar a \(p.nombre)", systemImage: "phone.fill") { cerrar(); estado.llamar(p) }
                                .labelStyle(.iconOnly).buttonStyle(.borderless).frame(minWidth: 44, minHeight: 44)
                        }
                    }
                    .onDelete { i in let ids = i.map { estado.agenda.personas[$0].id }; estado.cambiar { a in ids.forEach { a.quitar($0) } } }
                    Button("Añadir a alguien", systemImage: "plus") { nueva = true; ficha = Persona(nombre: "", telefono: "") }.accessibilityIdentifier("gente.nueva")
                }
                Section("Privacidad") {
                    Text("Sin cuenta, sin anuncios y sin conexión. Descuelga no ve tu agenda, solo el número que tú eliges, y lo guarda en este iPhone. No sabe si la llamada se contestó: te lo pregunta.")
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
    private var vale: Bool { !p.nombre.trimmingCharacters(in: .whitespaces).isEmpty && Agenda.limpio(p.telefono) != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button("Elegir de mis contactos", systemImage: "person.crop.circle") { Contacto.compartido.elegir { n, t in p.nombre = n; p.telefono = t } }.foregroundStyle(Color.verde).accessibilityIdentifier("ficha.contactos")
                    TextField("Nombre", text: $p.nombre).textContentType(.name).accessibilityIdentifier("ficha.nombre")
                    TextField("Teléfono", text: $p.telefono).textContentType(.telephoneNumber).keyboardType(.phonePad).accessibilityIdentifier("ficha.telefono")
                }
                Section {
                    Picker("Hablar", selection: $p.cada) { ForEach(Cada.opciones, id: \.self) { Text(Cada.nombre($0)) } }
                    TextField("Algo para preguntarle", text: $p.pendiente, axis: .vertical)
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
