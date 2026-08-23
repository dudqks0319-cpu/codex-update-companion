import Foundation

enum L10n {
    static var prefersKorean: Bool {
        Locale.preferredLanguages.first?.lowercased().hasPrefix("ko") == true
    }

    static func t(_ key: String, _ arguments: CVarArg...) -> String {
        let format = resourceBundle.localizedString(forKey: key, value: nil, table: nil)
        guard !arguments.isEmpty else {
            return format
        }
        return String(format: format, locale: .autoupdatingCurrent, arguments: arguments)
    }

    private static var resourceBundle: Bundle {
        guard
            let language = preferredLanguageCode,
            let path = Bundle.module.path(forResource: language, ofType: "lproj"),
            let bundle = Bundle(path: path)
        else {
            return .module
        }

        return bundle
    }

    private static var preferredLanguageCode: String? {
        guard let preferred = Locale.preferredLanguages.first?.lowercased() else {
            return nil
        }

        if preferred.hasPrefix("ko") {
            return "ko"
        }
        if preferred.hasPrefix("ja") {
            return "ja"
        }
        if preferred.hasPrefix("zh") {
            return "zh-Hans"
        }

        return "en"
    }
}
