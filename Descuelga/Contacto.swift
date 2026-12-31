import ContactsUI
import UIKit

/// El selector de contactos del iPhone. La app no pide permiso ni ve la agenda: solo recibe el número que se elige.
@MainActor
final class Contacto: NSObject, @preconcurrency CNContactPickerDelegate {
    static let compartido = Contacto()
    private var hecho: ((String, String) -> Void)?

    func elegir(_ f: @escaping (String, String) -> Void) {
        let escena = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first { $0.activationState == .foregroundActive }
        var arriba = escena?.keyWindow?.rootViewController
        while let x = arriba?.presentedViewController { arriba = x }
        guard let arriba else { return }
        hecho = f
        let v = CNContactPickerViewController()
        v.delegate = self
        v.displayedPropertyKeys = [CNContactPhoneNumbersKey]
        v.predicateForEnablingContact = NSPredicate(format: "phoneNumbers.@count > 0")
        v.predicateForSelectionOfContact = NSPredicate(value: false)
        arriba.present(v, animated: true)
    }

    func contactPicker(_ picker: CNContactPickerViewController, didSelect p: CNContactProperty) {
        guard let n = p.value as? CNPhoneNumber else { return }
        let c = p.contact
        let nombre = [c.givenName, c.familyName].filter { !$0.isEmpty }.joined(separator: " ")
        hecho?([nombre, c.organizationName, c.nickname].first { !$0.isEmpty } ?? "", n.stringValue)
        hecho = nil
    }
    func contactPickerDidCancel(_ picker: CNContactPickerViewController) { hecho = nil }
}
