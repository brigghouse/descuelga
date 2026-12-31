import SwiftUI

struct PorQueVista: View {
    @Environment(\.dismiss) private var cerrar
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    Text("Por qué llamar y no escribir").font(.system(.largeTitle, weight: .light)).accessibilityAddTraits(.isHeader)
                    parte("No es tan incómodo como parece", "Pidieron a 200 personas que retomaran el contacto con alguien, por teléfono o por correo, según un sorteo. Preferían escribir, porque creían que la llamada sería demasiado incómoda. Quienes llamaron se sintieron más unidos y no más incómodos.",
                          "Kumar y Epley, Journal of Experimental Psychology: General, 2021", "https://news.utexas.edu/phone-calls-create-stronger-bonds-than-text-based-communications")
                    parte("Alguien que llama acompaña", "En un ensayo con 240 personas que recibían comida en casa, la mayoría de 65 años o más, unos jóvenes con un poco de formación llamaron a la mitad durante cuatro semanas. Acabaron sintiéndose menos solas que las que no recibieron llamadas.",
                          "Kahlon y otros, JAMA Psychiatry, 2021", "https://pmc.ncbi.nlm.nih.gov/articles/PMC7903319")
                    parte("La voz y el estrés", "Después de un mal rato, a niñas de 7 a 12 años les bajó el cortisol al hablar con su madre, en persona o por teléfono. Con mensajes de chat, no.",
                          "Seltzer y otros, Evolution and Human Behavior, 2012", "https://pmc.ncbi.nlm.nih.gov/articles/PMC3277914")
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Lo que no se sabe").font(.title2).accessibilityAddTraits(.isHeader)
                        Text("Lo del cortisol se vio en niñas con sus madres: no se puede dar por hecho en adultos ni con amigos. El ensayo de las llamadas fue durante la pandemia, y de las dos escalas de soledad que usó solo una dio una diferencia clara. Y nadie ha probado esta app.")
                    }
                    Text("Descuelga no es un tratamiento. Si la soledad o la tristeza te pesan casi todos los días, cuéntaselo a tu médico o a alguien de confianza.").font(.footnote).foregroundStyle(Color.suave)
                }
                .padding(24).frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Color.papel.ignoresSafeArea()).foregroundStyle(Color.tinta)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Listo") { cerrar() } } }
        }
    }
    private func parte(_ a: String, _ x: String, _ fuente: String, _ url: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(a).font(.title2).accessibilityAddTraits(.isHeader)
            Text(x)
            if let u = URL(string: url) { Link(destination: u) { Text(fuente).underline().multilineTextAlignment(.leading) }.font(.footnote) }
        }
    }
}
