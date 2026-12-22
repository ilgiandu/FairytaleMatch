import Foundation
import Observation

enum AppLanguagePreference: String, CaseIterable, Identifiable {
    case system
    case italian
    case english

    var id: String { rawValue }

    var settingsTitle: String {
        switch self {
        case .system: return L10n.tr("settings.language.system")
        case .italian: return L10n.tr("settings.language.italian")
        case .english: return L10n.tr("settings.language.english")
        }
    }

    /// Language code used to load `.lproj` strings (`it` / `en`).
    var languageCode: String {
        switch self {
        case .system:
            return Self.deviceLanguageCode()
        case .italian:
            return "it"
        case .english:
            return "en"
        }
    }

    var resolvedLocale: Locale {
        Locale(identifier: languageCode)
    }

    /// Primary device language: Italian → `it`, anything else → `en`.
    static func deviceLanguageCode() -> String {
        guard let first = Locale.preferredLanguages.first else { return "en" }
        let code = Locale(identifier: first).language.languageCode?.identifier
            ?? String(first.prefix(2)).lowercased()
        return code == "it" ? "it" : "en"
    }

    static func preferenceMatchingDevice() -> AppLanguagePreference {
        deviceLanguageCode() == "it" ? .italian : .english
    }
}

@Observable
@MainActor
final class AppLanguageStore {
    static let shared = AppLanguageStore()

    private let storageKey = "gemmatch.language"

    var preference: AppLanguagePreference {
        didSet {
            UserDefaults.standard.set(preference.rawValue, forKey: storageKey)
            L10n.languageCode = preference.languageCode
        }
    }

    var locale: Locale { preference.resolvedLocale }
    var languageCode: String { preference.languageCode }

    private init() {
        // Launch policy: Italian device → Italian UI; any other device language → English.
        preference = .preferenceMatchingDevice()
        L10n.languageCode = preference.languageCode
    }

    /// Re-apply device language on open (Italian → IT, otherwise EN).
    func applyDeviceLanguageOnLaunch() {
        preference = .preferenceMatchingDevice()
    }
}

enum L10n {
    /// Updated whenever the in-app language preference changes.
    nonisolated(unsafe) static var languageCode: String = "en"

    static var locale: Locale { Locale(identifier: languageCode) }

    static func tr(_ key: String) -> String {
        NSLocalizedString(key, tableName: "Localizable", bundle: stringsBundle, value: key, comment: "")
    }

    static func trf(_ key: String, _ arguments: CVarArg...) -> String {
        let format = tr(key)
        return String(format: format, locale: locale, arguments: arguments)
    }

    private static var stringsBundle: Bundle {
        if let path = Bundle.main.path(forResource: languageCode, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            return bundle
        }
        return .main
    }
}
