import SwiftUI

@main
struct DescuelgaApp: App {
    @State private var estado = Estado()
    var body: some Scene {
        WindowGroup {
            HoyVista().environment(estado).tint(Color.verde)
                #if DEBUG
                .preferredColorScheme(ProcessInfo.processInfo.arguments.contains("-oscuro") ? .dark : nil)
                #endif
        }
    }
}
