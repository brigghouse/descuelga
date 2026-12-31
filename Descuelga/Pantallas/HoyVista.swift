import Nucleo
import SwiftUI

struct HoyVista: View {
    @Environment(Estado.self) private var estado
    @Environment(\.scenePhase) private var fase
    @State private var gente = false
    @State private var porque = false

    var body: some View {
        @Bindable var estado = estado
        NavigationStack {
            Group {
                if estado.agenda.personas.isEmpty { VaciaVista() }
                else if let p = estado.toca { TocaVista(p: p) }
                else { NadieVista { gente = true } }
            }
            .background(Color.papel.ignoresSafeArea()).foregroundStyle(Color.tinta)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button("Por qué llamar", systemImage: "questionmark") { porque = true }.accessibilityIdentifier("hoy.porque")
                    Button("Tu gente", systemImage: "person.2") { gente = true }.accessibilityIdentifier("hoy.gente")
                }
            }
        }
        .sheet(isPresented: $gente, onDismiss: estado.llamarAlCerrar) { GenteVista() }
        .sheet(isPresented: $porque) { PorQueVista() }
        .sheet(isPresented: $estado.preguntar) { TrasVista().interactiveDismissDisabled() }
        .onChange(of: fase) { _, f in if f == .active { estado.volver() } }
        .alert("No se ha podido llamar", isPresented: $estado.noPuedeLlamar) { Button("Vale", role: .cancel) {} } message: { Text("Este aparato no puede hacer llamadas, o el número no es válido.") }
        .alert("No se ha podido guardar", isPresented: $estado.falloAlGuardar) { Button("Vale", role: .cancel) {} } message: { Text("Puede que el iPhone esté sin espacio.") }
    }
}

/// Una persona y una losa verde. Nada más que decidir.
private struct TocaVista: View {
    @Environment(Estado.self) private var estado
    let p: Persona
    private var hace: String {
        guard let d = p.dias(estado.ahora) else { return "Aún no habéis hablado desde que usas Descuelga." }
        return d == 0 ? "Habéis hablado hoy." : d == 1 ? "Hablasteis ayer." : "Hablasteis hace \(d) días."
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(p.nombre).font(.system(size: 76, weight: .light)).minimumScaleFactor(0.4).lineLimit(3).accessibilityAddTraits(.isHeader).accessibilityIdentifier("hoy.nombre")
                    Text(hace).font(.title3).foregroundStyle(Color.suave)
                    if let e = Agenda.partes(p.telefono)?.extension_ { Text("Pide la extensión \(e).").font(.title3).foregroundStyle(Color.suave) }
                    PendienteVista(x: p.pendiente).padding(.top, 18)
                }
                .padding(24).frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
            Button { withAnimation { estado.cambiar { $0.saltar(p.id, .now) } } } label: { Text("Hoy no").font(.headline).foregroundStyle(Color.suave).frame(maxWidth: .infinity, minHeight: 52).contentShape(.rect) }
                .accessibilityIdentifier("hoy.no")
            Button { estado.llamar(p) } label: {
                VStack(spacing: 12) {
                    Image(systemName: "phone.fill").font(.system(size: 46))
                    Text("Llamar").font(.title.weight(.semibold))
                }
                .frame(maxWidth: .infinity, minHeight: 210).contentShape(.rect)
            }
            .buttonStyle(.plain).foregroundStyle(.white)
            .background(Color.losa.ignoresSafeArea(edges: .bottom))
            .accessibilityLabel("Llamar a \(p.nombre)").accessibilityIdentifier("hoy.llamar")
        }
    }
}

private struct PendienteVista: View {
    let x: String
    var body: some View {
        if !x.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text("Para preguntarle").font(.subheadline).foregroundStyle(Color.suave)
                Text(x).font(.title2)
            }
            .accessibilityElement(children: .combine)
        }
    }
}

private struct NadieVista: View {
    @Environment(Estado.self) private var estado
    let ver: () -> Void
    var body: some View {
        let n = estado.agenda.habladas(ultimos: 28, estado.ahora)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Hoy no toca nadie").font(.system(.largeTitle, weight: .light)).accessibilityAddTraits(.isHeader).accessibilityIdentifier("hoy.nadie")
                Text(n == 1 ? "Has hablado con alguien una vez en las últimas cuatro semanas." : "Has hablado \(n) veces con tu gente en las últimas cuatro semanas.").font(.title3).foregroundStyle(Color.suave)
                Button("Llamar a alguien igualmente", action: ver).buttonStyle(BotonLleno(principal: false)).padding(.top, 12)
            }
            .padding(24).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct VaciaVista: View {
    @State private var nueva: Persona?
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("¿Con quién hace tiempo que no hablas?").font(.system(.largeTitle, weight: .light)).accessibilityAddTraits(.isHeader)
                    Text("Elige a unas pocas personas. Cada día verás como mucho a una, cuando toque llamarla.").font(.title3).foregroundStyle(Color.suave)
                }
                .padding(24).frame(maxWidth: .infinity, alignment: .leading)
            }
            Button("Añadir a alguien") { nueva = Persona(nombre: "", telefono: "") }.buttonStyle(BotonLleno()).padding(24).accessibilityIdentifier("vacia.nueva")
        }
        .sheet(item: $nueva) { FichaVista(p: $0, esNueva: true) }
    }
}

/// Al volver de la llamada.
private struct TrasVista: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var hablado = false
    @State private var nota = ""
    @FocusState private var escribe: Bool

    var body: some View {
        let m = estado.agenda.marcada, p = m.flatMap { estado.agenda.persona($0.id) }, nombre = p?.nombre ?? ""
        let hoy = m.map { Calendar.current.isDate($0.fecha, inSameDayAs: estado.ahora) } ?? true
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if hablado {
                    Text("¿Algo para preguntarle la próxima vez?").font(.system(.title, weight: .light)).accessibilityAddTraits(.isHeader)
                    TextField("Cómo le fue la entrevista", text: $nota, axis: .vertical).lineLimit(2...5).focused($escribe).padding(16).background(Color.caja, in: .rect(cornerRadius: 14)).accessibilityIdentifier("tras.nota")
                    Button("Guardar") { acabar(true) }.buttonStyle(BotonLleno()).accessibilityIdentifier("tras.guardar")
                } else {
                    Text(hoy ? "¿Has hablado con \(nombre)?" : "Llamaste a \(nombre) el \(m?.fecha.formatted(.dateTime.weekday(.wide).day().month(.wide)) ?? ""). ¿Hablasteis?").font(.system(.title, weight: .light)).accessibilityAddTraits(.isHeader)
                    Button("Sí") { hablado = true; escribe = true }.buttonStyle(BotonLleno()).accessibilityIdentifier("tras.si")
                    Button("No hemos hablado") { acabar(false) }.buttonStyle(BotonLleno(principal: false)).accessibilityIdentifier("tras.no")
                    // Se puede volver a la app en plena llamada para mirar lo apuntado. Se pregunta otra vez al volver.
                    if let m, abs(estado.ahora.timeIntervalSince(m.fecha)) < 3 * 3600 {
                        PendienteVista(x: p?.pendiente ?? "")
                        Button { cerrar() } label: { Text("Seguimos hablando").font(.headline).foregroundStyle(Color.suave).frame(maxWidth: .infinity, minHeight: 48).contentShape(.rect) }.accessibilityIdentifier("tras.luego")
                    }
                }
            }
            .padding(24).padding(.top, 16).frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.papel.ignoresSafeArea()).foregroundStyle(Color.tinta).presentationDetents([.medium, .large])
    }
    private func acabar(_ si: Bool) { estado.cambiar { $0.responder(hablado: si, pendiente: nota) }; cerrar() }
}
