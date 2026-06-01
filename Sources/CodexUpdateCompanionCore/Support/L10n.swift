import Foundation

enum L10n {
    static var prefersKorean: Bool {
        Locale.preferredLanguages.first?.lowercased().hasPrefix("ko") == true
    }

    static func t(_ key: String, _ arguments: CVarArg...) -> String {
        let format = NSLocalizedString(key, bundle: .module, comment: "")
        guard !arguments.isEmpty else {
            return format
        }
        return String(format: format, locale: .autoupdatingCurrent, arguments: arguments)
    }
}
