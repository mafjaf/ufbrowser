import Foundation
import WebKit
import AppKit

enum SearchEngine: String, Codable, CaseIterable, Identifiable {
    case google
    case duckduckgo
    case bing
    case yahooJapan
    case brave
    case startpage
    case ecosia
    case custom

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .google: return "Google"
        case .duckduckgo: return "DuckDuckGo"
        case .bing: return "Bing"
        case .yahooJapan: return "Yahoo! JAPAN"
        case .brave: return "Brave Search"
        case .startpage: return "Startpage"
        case .ecosia: return "Ecosia"
        case .custom: return L10n.tr("Custom")
        }
    }

    func searchURL(for query: String) -> URL? {
        guard self != .custom else { return nil }
        let encoded = SearchEngine.encodedQuery(query)
        guard !encoded.isEmpty else { return nil }
        let base: String
        switch self {
        case .google: base = "https://www.google.com/search?q="
        case .duckduckgo: base = "https://duckduckgo.com/?q="
        case .bing: base = "https://www.bing.com/search?q="
        case .yahooJapan: base = "https://search.yahoo.co.jp/search?p="
        case .brave: base = "https://search.brave.com/search?q="
        case .startpage: base = "https://www.startpage.com/sp/search?query="
        case .ecosia: base = "https://www.ecosia.org/search?q="
        case .custom: return nil
        }
        return URL(string: base + encoded)
    }

    static func encodedQuery(_ query: String) -> String {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&+=?#")
        return trimmed.addingPercentEncoding(withAllowedCharacters: allowed) ?? trimmed
    }
}

enum TabLayout: String, Codable, CaseIterable, Identifiable {
    case top
    case sidebar

    var id: String { rawValue }

    var title: String {
        switch self {
        case .top: return L10n.tr("Top")
        case .sidebar: return L10n.tr("Sidebar")
        }
    }
}

enum Density: String, Codable, CaseIterable, Identifiable {
    case compact
    case regular
    case comfy

    var id: String { rawValue }

    var title: String {
        switch self {
        case .compact: return L10n.tr("Compact")
        case .regular: return L10n.tr("Regular")
        case .comfy: return L10n.tr("Comfy")
        }
    }
}

enum AppearanceMode: String, Codable, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return L10n.tr("System")
        case .light: return L10n.tr("Light")
        case .dark: return L10n.tr("Dark")
        }
    }
}

enum ThemePreset: String, Codable, CaseIterable, Identifiable {
    case darkGlass
    case midnight
    case nord
    case solarized
    case paper
    case neon

    var id: String { rawValue }

    var title: String {
        switch self {
        case .darkGlass: return L10n.tr("Dark Glass")
        case .midnight: return L10n.tr("Midnight")
        case .nord: return L10n.tr("Nord")
        case .solarized: return L10n.tr("Solarized")
        case .paper: return L10n.tr("Paper")
        case .neon: return L10n.tr("Neon")
        }
    }
}

enum StartBackground: String, Codable, CaseIterable, Identifiable {
    case gradient
    case wallpaper

    var id: String { rawValue }

    var title: String {
        switch self {
        case .gradient: return L10n.tr("Gradient")
        case .wallpaper: return L10n.tr("Wallpaper")
        }
    }
}

enum GradientPreset: String, Codable, CaseIterable, Identifiable {
    case aurora
    case sunset
    case mono
    case neon

    var id: String { rawValue }

    var title: String {
        switch self {
        case .aurora: return L10n.tr("Aurora")
        case .sunset: return L10n.tr("Sunset")
        case .mono: return L10n.tr("Mono")
        case .neon: return L10n.tr("Neon")
        }
    }
}

enum EffectsLevel: String, Codable, CaseIterable, Identifiable {
    case off
    case subtle
    case full

    var id: String { rawValue }

    var title: String {
        switch self {
        case .off: return L10n.tr("Off")
        case .subtle: return L10n.tr("Subtle")
        case .full: return L10n.tr("Full")
        }
    }
}

enum NotificationPosition: String, Codable, CaseIterable, Identifiable {
    case topTrailing
    case topLeading
    case bottomTrailing
    case bottomLeading

    var id: String { rawValue }

    var title: String {
        switch self {
        case .topTrailing: return L10n.tr("Top Right")
        case .topLeading: return L10n.tr("Top Left")
        case .bottomTrailing: return L10n.tr("Bottom Right")
        case .bottomLeading: return L10n.tr("Bottom Left")
        }
    }
}

enum AppLanguage: String, Codable, CaseIterable, Identifiable {
    case system
    case japanese
    case english

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return L10n.tr("System")
        case .japanese: return L10n.tr("Japanese")
        case .english: return L10n.tr("English")
        }
    }

    var appleLanguages: [String]? {
        switch self {
        case .system: return nil
        case .japanese: return ["ja"]
        case .english: return ["en"]
        }
    }

    var appleLocale: String? {
        switch self {
        case .system: return nil
        case .japanese: return "ja_JP"
        case .english: return "en_US"
        }
    }
}

enum NewTabBehavior: String, Codable, CaseIterable, Identifiable {
    case startPage
    case homepage
    case blank

    var id: String { rawValue }

    var title: String {
        switch self {
        case .startPage: return L10n.tr("Start Page")
        case .homepage: return L10n.tr("Homepage")
        case .blank: return L10n.tr("Blank Page")
        }
    }
}

enum WallpaperFit: String, Codable, CaseIterable, Identifiable {
    case fill
    case fit
    case stretch

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fill: return L10n.tr("Fill")
        case .fit: return L10n.tr("Fit")
        case .stretch: return L10n.tr("Stretch")
        }
    }
}

enum StartPageTextColor: String, Codable, CaseIterable, Identifiable {
    case auto
    case white
    case black

    var id: String { rawValue }

    var title: String {
        switch self {
        case .auto: return L10n.tr("Auto")
        case .white: return L10n.tr("White")
        case .black: return L10n.tr("Black")
        }
    }
}

enum ClockFormat: String, Codable, CaseIterable, Identifiable {
    case system
    case twelveHour
    case twentyFourHour

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return L10n.tr("System")
        case .twelveHour: return L10n.tr("12-hour")
        case .twentyFourHour: return L10n.tr("24-hour")
        }
    }
}

enum QuickLinksSource: String, Codable, CaseIterable, Identifiable {
    case bookmarks
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .bookmarks: return L10n.tr("Bookmarks")
        case .custom: return L10n.tr("Custom")
        }
    }
}

struct QuickLink: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var title: String
    var urlString: String
    var url: URL? { URL(string: urlString) }
}

enum PanelSection: Hashable {
    case tabs
    case library(SidebarSection)
}

enum TabKind: String, Codable, Hashable {
    case web
    case settings
}

struct LayoutConfig: Codable, Equatable {
    var tabLayout: TabLayout = .sidebar
    var density: Density = .regular
    var panelWidth: Double = 240
    var compactToolbar: Bool = false
    var librarySection: SidebarSection = .bookmarks

    init() {}

    private enum CodingKeys: String, CodingKey {
        case tabLayout
        case density
        case panelWidth
        case compactToolbar
        case librarySection
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        tabLayout = LayoutConfig.value(container, .tabLayout, .sidebar)
        density = LayoutConfig.value(container, .density, .regular)
        panelWidth = min(max(LayoutConfig.value(container, .panelWidth, 240), 200), 360)
        compactToolbar = LayoutConfig.value(container, .compactToolbar, false)
        librarySection = LayoutConfig.value(container, .librarySection, .bookmarks)
    }

    private static func value<T: Decodable>(_ container: KeyedDecodingContainer<CodingKeys>, _ key: CodingKeys, _ fallback: T) -> T {
        ((try? container.decodeIfPresent(T.self, forKey: key)) ?? nil) ?? fallback
    }
}

struct ThemeConfig: Codable, Equatable {
    var preset: ThemePreset = .darkGlass
    var appearance: AppearanceMode = .dark
    var accentHex: String = ""
    var cornerRadius: Double = 10
    var glassIntensity: Double = 0.7

    init() {}

    private enum CodingKeys: String, CodingKey {
        case preset
        case appearance
        case accentHex
        case cornerRadius
        case glassIntensity
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        preset = ThemeConfig.value(container, .preset, .darkGlass)
        appearance = ThemeConfig.value(container, .appearance, .dark)
        accentHex = ThemeConfig.value(container, .accentHex, "")
        cornerRadius = min(max(ThemeConfig.value(container, .cornerRadius, 10), 0), 24)
        glassIntensity = min(max(ThemeConfig.value(container, .glassIntensity, 0.7), 0), 1)
    }

    private static func value<T: Decodable>(_ container: KeyedDecodingContainer<CodingKeys>, _ key: CodingKeys, _ fallback: T) -> T {
        ((try? container.decodeIfPresent(T.self, forKey: key)) ?? nil) ?? fallback
    }
}

struct StartPageConfig: Codable, Equatable {
    var background: StartBackground = .gradient
    var gradient: GradientPreset = .aurora
    var wallpaperPath: String = ""
    var wallpaperBlur: Double = 12
    var wallpaperDim: Double = 0.35
    var wallpaperFit: WallpaperFit = .fill
    var wallpaperTextColor: StartPageTextColor = .auto
    var parallax: Bool = true
    var showClock: Bool = true
    var clockFormat: ClockFormat = .system
    var showSeconds: Bool = false
    var showDate: Bool = true
    var greetingName: String = ""
    var showSearchField: Bool = true
    var showQuickLinks: Bool = true
    var quickLinkCount: Int = 8
    var quickLinksSource: QuickLinksSource = .bookmarks
    var customQuickLinks: [QuickLink] = []
    var showRecentHistory: Bool = false
    var recentHistoryCount: Int = 6

    init() {}

    private enum CodingKeys: String, CodingKey {
        case background
        case gradient
        case wallpaperPath
        case wallpaperBlur
        case wallpaperDim
        case wallpaperFit
        case wallpaperTextColor
        case parallax
        case showClock
        case clockFormat
        case showSeconds
        case showDate
        case greetingName
        case showSearchField
        case showQuickLinks
        case quickLinkCount
        case quickLinksSource
        case customQuickLinks
        case showRecentHistory
        case recentHistoryCount
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        background = StartPageConfig.value(container, .background, .gradient)
        gradient = StartPageConfig.value(container, .gradient, .aurora)
        wallpaperPath = StartPageConfig.value(container, .wallpaperPath, "")
        wallpaperBlur = min(max(StartPageConfig.value(container, .wallpaperBlur, 12), 0), 40)
        wallpaperDim = min(max(StartPageConfig.value(container, .wallpaperDim, 0.35), 0), 0.9)
        wallpaperFit = StartPageConfig.value(container, .wallpaperFit, .fill)
        wallpaperTextColor = StartPageConfig.value(container, .wallpaperTextColor, .auto)
        parallax = StartPageConfig.value(container, .parallax, true)
        showClock = StartPageConfig.value(container, .showClock, true)
        clockFormat = StartPageConfig.value(container, .clockFormat, .system)
        showSeconds = StartPageConfig.value(container, .showSeconds, false)
        showDate = StartPageConfig.value(container, .showDate, true)
        greetingName = StartPageConfig.value(container, .greetingName, "")
        showSearchField = StartPageConfig.value(container, .showSearchField, true)
        showQuickLinks = StartPageConfig.value(container, .showQuickLinks, true)
        quickLinkCount = min(max(StartPageConfig.value(container, .quickLinkCount, 8), 0), 24)
        quickLinksSource = StartPageConfig.value(container, .quickLinksSource, .bookmarks)
        customQuickLinks = StartPageConfig.value(container, .customQuickLinks, [])
        showRecentHistory = StartPageConfig.value(container, .showRecentHistory, false)
        recentHistoryCount = min(max(StartPageConfig.value(container, .recentHistoryCount, 6), 0), 12)
    }

    private static func value<T: Decodable>(_ container: KeyedDecodingContainer<CodingKeys>, _ key: CodingKeys, _ fallback: T) -> T {
        ((try? container.decodeIfPresent(T.self, forKey: key)) ?? nil) ?? fallback
    }
}

struct EffectsConfig: Codable, Equatable {
    var level: EffectsLevel = .subtle
    var respectReduceMotion: Bool = true

    init() {}

    private enum CodingKeys: String, CodingKey {
        case level
        case respectReduceMotion
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        level = EffectsConfig.value(container, .level, .subtle)
        respectReduceMotion = EffectsConfig.value(container, .respectReduceMotion, true)
    }

    private static func value<T: Decodable>(_ container: KeyedDecodingContainer<CodingKeys>, _ key: CodingKeys, _ fallback: T) -> T {
        ((try? container.decodeIfPresent(T.self, forKey: key)) ?? nil) ?? fallback
    }
}

enum DNSMode: String, Codable, CaseIterable, Identifiable {
    case plain
    case doh

    var id: String { rawValue }

    var title: String {
        switch self {
        case .plain: return L10n.tr("Plain DNS")
        case .doh: return L10n.tr("DNS over HTTPS")
        }
    }
}

struct DNSConfig: Codable, Equatable {
    var enabled: Bool = false
    var mode: DNSMode = .plain
    var server: String = "8.8.8.8"
    var dohURL: String = "https://cloudflare-dns.com/dns-query"
    var fallbackToSystem: Bool = true

    init() {}

    private enum CodingKeys: String, CodingKey {
        case enabled
        case mode
        case server
        case dohURL
        case fallbackToSystem
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        enabled = DNSConfig.value(container, .enabled, false)
        mode = DNSConfig.value(container, .mode, .plain)
        server = DNSConfig.value(container, .server, "8.8.8.8")
        dohURL = DNSConfig.value(container, .dohURL, "https://cloudflare-dns.com/dns-query")
        fallbackToSystem = DNSConfig.value(container, .fallbackToSystem, true)
    }

    private static func value<T: Decodable>(_ container: KeyedDecodingContainer<CodingKeys>, _ key: CodingKeys, _ fallback: T) -> T {
        ((try? container.decodeIfPresent(T.self, forKey: key)) ?? nil) ?? fallback
    }
}

struct UpdateConfig: Codable, Equatable {
    var autoCheck: Bool = true
    var repository: String = "mafjaf/ufbrowser"

    init() {}

    private enum CodingKeys: String, CodingKey {
        case autoCheck
        case repository
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        autoCheck = UpdateConfig.value(container, .autoCheck, true)
        repository = UpdateConfig.value(container, .repository, "mafjaf/ufbrowser")
    }

    private static func value<T: Decodable>(_ container: KeyedDecodingContainer<CodingKeys>, _ key: CodingKeys, _ fallback: T) -> T {
        ((try? container.decodeIfPresent(T.self, forKey: key)) ?? nil) ?? fallback
    }
}

struct NotificationConfig: Codable, Equatable {
    var enabled: Bool = true
    var showRestorePrompt: Bool = true
    var autoHideRestorePrompt: Bool = false
    var restoreAutoHideDelay: Double = 20
    var showUpdateBanner: Bool = true
    var autoHideUpdateBanner: Bool = false
    var updateAutoHideDelay: Double = 15
    var position: NotificationPosition = .topTrailing

    init() {}

    private enum CodingKeys: String, CodingKey {
        case enabled
        case showRestorePrompt
        case autoHideRestorePrompt
        case restoreAutoHideDelay
        case showUpdateBanner
        case autoHideUpdateBanner
        case updateAutoHideDelay
        case position
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        enabled = NotificationConfig.value(container, .enabled, true)
        showRestorePrompt = NotificationConfig.value(container, .showRestorePrompt, true)
        autoHideRestorePrompt = NotificationConfig.value(container, .autoHideRestorePrompt, false)
        restoreAutoHideDelay = min(max(NotificationConfig.value(container, .restoreAutoHideDelay, 20), 5), 120)
        showUpdateBanner = NotificationConfig.value(container, .showUpdateBanner, true)
        autoHideUpdateBanner = NotificationConfig.value(container, .autoHideUpdateBanner, false)
        updateAutoHideDelay = min(max(NotificationConfig.value(container, .updateAutoHideDelay, 15), 5), 120)
        position = NotificationConfig.value(container, .position, .topTrailing)
    }

    private static func value<T: Decodable>(_ container: KeyedDecodingContainer<CodingKeys>, _ key: CodingKeys, _ fallback: T) -> T {
        ((try? container.decodeIfPresent(T.self, forKey: key)) ?? nil) ?? fallback
    }
}

struct BrowserSettings: Codable {
    var language: AppLanguage = .system
    var searchEngine: SearchEngine = .google
    var customSearchURL: String = ""
    var homepage: String = ""
    var newTabBehavior: NewTabBehavior = .startPage
    var startupBehavior: NewTabBehavior = .startPage
    var defaultZoom: Double = 1.0
    var enableAdBlock: Bool = true
    var enableUserscripts: Bool = true
    var discardDelay: Double = 60
    var customUserAgent: String = ""
    var layout: LayoutConfig = LayoutConfig()
    var theme: ThemeConfig = ThemeConfig()
    var startPage: StartPageConfig = StartPageConfig()
    var effects: EffectsConfig = EffectsConfig()
    var dns: DNSConfig = DNSConfig()
    var updates: UpdateConfig = UpdateConfig()
    var notifications: NotificationConfig = NotificationConfig()

    init() {}

    private enum CodingKeys: String, CodingKey {
        case language
        case searchEngine
        case customSearchURL
        case homepage
        case newTabBehavior
        case startupBehavior
        case defaultZoom
        case enableAdBlock
        case enableUserscripts
        case discardDelay
        case customUserAgent
        case layout
        case theme
        case startPage
        case effects
        case dns
        case updates
        case notifications
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        language = BrowserSettings.value(container, .language, .system)
        searchEngine = BrowserSettings.value(container, .searchEngine, .google)
        customSearchURL = BrowserSettings.value(container, .customSearchURL, "")
        homepage = BrowserSettings.value(container, .homepage, "")
        newTabBehavior = BrowserSettings.value(container, .newTabBehavior, .startPage)
        startupBehavior = BrowserSettings.value(container, .startupBehavior, .startPage)
        defaultZoom = min(max(BrowserSettings.value(container, .defaultZoom, 1.0), 0.5), 2.0)
        enableAdBlock = BrowserSettings.value(container, .enableAdBlock, true)
        enableUserscripts = BrowserSettings.value(container, .enableUserscripts, true)
        discardDelay = BrowserSettings.value(container, .discardDelay, 60)
        customUserAgent = BrowserSettings.value(container, .customUserAgent, "")
        layout = BrowserSettings.value(container, .layout, LayoutConfig())
        theme = BrowserSettings.value(container, .theme, ThemeConfig())
        startPage = BrowserSettings.value(container, .startPage, StartPageConfig())
        effects = BrowserSettings.value(container, .effects, EffectsConfig())
        dns = BrowserSettings.value(container, .dns, DNSConfig())
        updates = BrowserSettings.value(container, .updates, UpdateConfig())
        notifications = BrowserSettings.value(container, .notifications, NotificationConfig())

        if discardDelay < 0 {
            discardDelay = 0
        } else if discardDelay > 0 {
            discardDelay = min(max(discardDelay, 10), 3600)
        }
    }

    func searchURL(for query: String) -> URL? {
        if searchEngine == .custom {
            let template = customSearchURL.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !template.isEmpty else {
                return SearchEngine.google.searchURL(for: query)
            }
            let encoded = SearchEngine.encodedQuery(query)
            guard !encoded.isEmpty else { return nil }
            let target: String
            if template.contains("%s") {
                target = template.replacingOccurrences(of: "%s", with: encoded)
            } else if template.contains("{query}") {
                target = template.replacingOccurrences(of: "{query}", with: encoded)
            } else {
                target = template + encoded
            }
            return URL(string: target)
        }
        return searchEngine.searchURL(for: query)
    }

    var normalizedHomepageURL: URL? {
        let trimmed = homepage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let url = URL(string: trimmed), let scheme = url.scheme?.lowercased(), !scheme.isEmpty {
            return url
        }
        return URL(string: "https://" + trimmed)
    }

    private static func value<T: Decodable>(_ container: KeyedDecodingContainer<CodingKeys>, _ key: CodingKeys, _ fallback: T) -> T {
        ((try? container.decodeIfPresent(T.self, forKey: key)) ?? nil) ?? fallback
    }
}

struct Bookmark: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var title: String
    var urlString: String
    var dateAdded: Date = Date()
    var url: URL? { URL(string: urlString) }
}

struct HistoryEntry: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var title: String
    var urlString: String
    var date: Date = Date()
    var url: URL? { URL(string: urlString) }
}

enum DownloadState: String, Codable {
    case downloading
    case completed
    case failed
    case cancelled
}

struct DownloadItem: Identifiable, Hashable {
    let id: UUID = UUID()
    var filename: String
    var urlString: String
    var progress: Double = 0
    var state: DownloadState = .downloading
    var localPath: String = ""
    var errorMessage: String = ""
    var totalBytes: Int64 = 0
    var receivedBytes: Int64 = 0
    var url: URL? { URL(string: urlString) }
    var localURL: URL? { localPath.isEmpty ? nil : URL(fileURLWithPath: localPath) }
}

enum SidebarSection: String, Codable, CaseIterable, Identifiable, Hashable {
    case bookmarks
    case history
    case downloads

    var id: String { rawValue }

    var title: String {
        switch self {
        case .bookmarks: return L10n.tr("Bookmarks")
        case .history: return L10n.tr("History")
        case .downloads: return L10n.tr("Downloads")
        }
    }

    var icon: String {
        switch self {
        case .bookmarks: return "book"
        case .history: return "clock"
        case .downloads: return "arrow.down.circle"
        }
    }
}

final class BrowserTab: ObservableObject, Identifiable {
    let id = UUID()
    let isPrivate: Bool

    @Published var kind: TabKind
    @Published var title: String
    @Published var url: URL?
    @Published var isLoading: Bool = false
    @Published var estimatedProgress: Double = 0
    @Published var canGoBack: Bool = false
    @Published var canGoForward: Bool = false
    @Published var isDiscarded: Bool = false

    var pendingURL: URL?
    var webView: WKWebView?
    var coordinator: TabCoordinator?
    var lastActivated: Date = Date()

    init(url: URL? = nil, isPrivate: Bool = false, kind: TabKind = .web) {
        self.url = url
        self.pendingURL = url
        self.isPrivate = isPrivate
        self.kind = kind
        self.title = url?.host ?? ""
    }

    var isSettings: Bool {
        kind == .settings
    }

    var displayTitle: String {
        if kind == .settings {
            return L10n.tr("Settings")
        }
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return url?.host ?? L10n.tr("New Tab")
        }
        return trimmed
    }
}
