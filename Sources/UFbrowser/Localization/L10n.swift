import Foundation

enum L10n {
    static func tr(_ key: String) -> String {
        NSLocalizedString(key, comment: "")
    }

    static func format(_ key: String, _ args: CVarArg...) -> String {
        String(format: tr(key), locale: Locale.current, arguments: args)
    }

    static func locale(for language: AppLanguage) -> Locale {
        switch language {
        case .system:
            return .current
        case .japanese:
            return Locale(identifier: "ja_JP")
        case .english:
            return Locale(identifier: "en_US")
        }
    }
}
