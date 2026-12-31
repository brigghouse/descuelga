import SwiftUI
import UIKit

extension Color {
    init(_ h: UInt32) { self.init(red: Double(h >> 16 & 255) / 255, green: Double(h >> 8 & 255) / 255, blue: Double(h & 255) / 255) }
    private static func par(_ a: UInt32, _ b: UInt32) -> Color { Color(UIColor { UIColor(Color($0.userInterfaceStyle == .dark ? b : a)) }) }
    static let papel = par(0xEDF1F5, 0x0C1420)
    static let caja = par(0xFFFFFF, 0x182334)
    static let tinta = par(0x0F1E36, 0xEDF1F5)
    static let suave = par(0x51607A, 0xA3B1C6)
    /// El verde de descolgar. Para textos y dibujos sobre el fondo.
    static let verde = par(0x0F6B3A, 0x6FD79B)
    /// El verde de la losa, con letra blanca encima.
    static let losa = Color(0x12703E)
}

struct BotonLleno: ButtonStyle {
    var principal = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).multilineTextAlignment(.center).frame(maxWidth: .infinity, minHeight: 56).padding(.horizontal, 16)
            .background(principal ? Color.losa : Color.caja, in: .rect(cornerRadius: 28)).foregroundStyle(principal ? .white : Color.tinta)
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}
