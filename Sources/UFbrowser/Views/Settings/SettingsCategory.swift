import Foundation

enum SettingsCategory: String, CaseIterable, Identifiable {
    case general
    case appearance
    case layout
    case startPage
    case search
    case performance
    case content
    case network
    case notifications
    case advanced

    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: return L10n.tr("General")
        case .appearance: return L10n.tr("Appearance")
        case .layout: return L10n.tr("Layout")
        case .startPage: return L10n.tr("Start Page")
        case .search: return L10n.tr("Search")
        case .performance: return L10n.tr("Performance")
        case .content: return L10n.tr("Content")
        case .network: return L10n.tr("Network")
        case .notifications: return L10n.tr("Notifications")
        case .advanced: return L10n.tr("Advanced")
        }
    }

    var subtitle: String {
        switch self {
        case .general: return L10n.tr("Language, startup, and defaults.")
        case .appearance: return L10n.tr("Colors, contrast, and shape.")
        case .layout: return L10n.tr("Tabs, density, and the side panel.")
        case .startPage: return L10n.tr("Background, clock, and quick links.")
        case .search: return L10n.tr("Search engine and custom search.")
        case .performance: return L10n.tr("Tab discarding and memory.")
        case .content: return L10n.tr("Blocking and userscripts.")
        case .network: return L10n.tr("DNS over HTTPS and connectivity.")
        case .notifications: return L10n.tr("Restore and update cards.")
        case .advanced: return L10n.tr("Updates, user agent, and settings files.")
        }
    }

    var icon: String {
        switch self {
        case .general: return "slider.horizontal.3"
        case .appearance: return "paintpalette"
        case .layout: return "rectangle.3.group"
        case .startPage: return "house"
        case .search: return "magnifyingglass"
        case .performance: return "speedometer"
        case .content: return "shield.lefthalf.filled"
        case .network: return "network"
        case .notifications: return "bell.badge"
        case .advanced: return "gearshape.2"
        }
    }

    var showsPreview: Bool {
        switch self {
        case .appearance, .layout, .startPage: return true
        case .general, .search, .performance, .content, .network, .notifications, .advanced: return false
        }
    }
}

struct SettingsSearchEntry: Identifiable, Hashable {
    let id: String
    let category: SettingsCategory
    let title: String
    let keywords: [String]
}

enum SettingsSearchIndex {
    static let entries: [SettingsSearchEntry] = [
        SettingsSearchEntry(id: "cat-general", category: .general, title: L10n.tr("General"), keywords: ["general", "一般", "基本"]),
        SettingsSearchEntry(id: "language", category: .general, title: L10n.tr("Language"), keywords: ["language", "言語", "日本語", "english", "英語"]),
        SettingsSearchEntry(id: "new-tab", category: .general, title: L10n.tr("New tab"), keywords: ["new tab", "新規タブ", "タブ", "起動"]),
        SettingsSearchEntry(id: "startup", category: .general, title: L10n.tr("Startup"), keywords: ["startup", "起動", "起動時"]),
        SettingsSearchEntry(id: "homepage", category: .general, title: L10n.tr("Homepage"), keywords: ["homepage", "ホームページ", "ホーム"]),
        SettingsSearchEntry(id: "default-zoom", category: .general, title: L10n.tr("Default zoom"), keywords: ["zoom", "ズーム", "拡大", "縮小"]),

        SettingsSearchEntry(id: "cat-appearance", category: .appearance, title: L10n.tr("Appearance"), keywords: ["appearance", "theme", "外観", "テーマ", "色"]),
        SettingsSearchEntry(id: "theme-preset", category: .appearance, title: L10n.tr("Theme preset"), keywords: ["theme", "preset", "style", "テーマ", "プリセット", "dark glass", "midnight", "nord", "solarized", "paper", "neon"]),
        SettingsSearchEntry(id: "appearance-mode", category: .appearance, title: L10n.tr("Appearance mode"), keywords: ["light", "dark", "system", "ライト", "ダーク", "システム", "明るさ"]),
        SettingsSearchEntry(id: "accent-color", category: .appearance, title: L10n.tr("Accent color"), keywords: ["accent", "tint", "color", "アクセント", "色", "ハイライト"]),
        SettingsSearchEntry(id: "corner-radius", category: .appearance, title: L10n.tr("Corner radius"), keywords: ["corner", "radius", "rounded", "角", "丸み", "角丸"]),
        SettingsSearchEntry(id: "glass-intensity", category: .appearance, title: L10n.tr("Glass intensity"), keywords: ["glass", "blur", "transparency", "ガラス", "ぼかし", "透明度"]),

        SettingsSearchEntry(id: "cat-layout", category: .layout, title: L10n.tr("Layout"), keywords: ["layout", "tabs", "sidebar", "レイアウト", "タブ", "サイドバー"]),
        SettingsSearchEntry(id: "tab-layout", category: .layout, title: L10n.tr("Tab layout"), keywords: ["tabs", "top", "sidebar", "vertical", "タブ", "上部", "サイドバー", "縦"]),
        SettingsSearchEntry(id: "density", category: .layout, title: L10n.tr("Density"), keywords: ["compact", "regular", "comfy", "spacing", "密度", "コンパクト", "標準"]),
        SettingsSearchEntry(id: "panel-width", category: .layout, title: L10n.tr("Panel width"), keywords: ["sidebar", "width", "panel", "パネル", "幅", "サイドバー"]),
        SettingsSearchEntry(id: "compact-toolbar", category: .layout, title: L10n.tr("Compact toolbar"), keywords: ["toolbar", "compact", "height", "ツールバー", "コンパクト"]),

        SettingsSearchEntry(id: "cat-start-page", category: .startPage, title: L10n.tr("Start Page"), keywords: ["start page", "background", "wallpaper", "スタートページ", "背景", "壁紙"]),
        SettingsSearchEntry(id: "start-background", category: .startPage, title: L10n.tr("Background"), keywords: ["background", "gradient", "wallpaper", "背景", "グラデーション", "壁紙"]),
        SettingsSearchEntry(id: "start-gradient", category: .startPage, title: L10n.tr("Gradient"), keywords: ["gradient", "aurora", "sunset", "mono", "neon", "グラデーション", "オーロラ", "サンセット"]),
        SettingsSearchEntry(id: "wallpaper", category: .startPage, title: L10n.tr("Wallpaper"), keywords: ["wallpaper", "photo", "image", "picture", "壁紙", "写真", "画像"]),
        SettingsSearchEntry(id: "wallpaper-fit", category: .startPage, title: L10n.tr("Wallpaper fit"), keywords: ["fill", "fit", "stretch", "size", "表示", "サイズ", "画面", "引き伸ばし"]),
        SettingsSearchEntry(id: "wallpaper-blur", category: .startPage, title: L10n.tr("Wallpaper blur"), keywords: ["blur", "wallpaper", "ぼかし", "壁紙"]),
        SettingsSearchEntry(id: "wallpaper-dim", category: .startPage, title: L10n.tr("Wallpaper dim"), keywords: ["dim", "darken", "wallpaper", "暗さ", "暗く", "壁紙"]),
        SettingsSearchEntry(id: "wallpaper-text-color", category: .startPage, title: L10n.tr("Text color"), keywords: ["text color", "white", "black", "auto", "文字色", "白", "黒", "自動"]),
        SettingsSearchEntry(id: "parallax", category: .startPage, title: L10n.tr("Parallax"), keywords: ["parallax", "hover", "motion", "視差", "動き"]),
        SettingsSearchEntry(id: "clock", category: .startPage, title: L10n.tr("Clock"), keywords: ["clock", "time", "時計", "時刻"]),
        SettingsSearchEntry(id: "clock-format", category: .startPage, title: L10n.tr("Clock format"), keywords: ["12-hour", "24-hour", "12時間", "24時間", "時刻"]),
        SettingsSearchEntry(id: "show-seconds", category: .startPage, title: L10n.tr("Show seconds"), keywords: ["seconds", "秒"]),
        SettingsSearchEntry(id: "show-date", category: .startPage, title: L10n.tr("Show date"), keywords: ["date", "日付"]),
        SettingsSearchEntry(id: "greeting", category: .startPage, title: L10n.tr("Greeting name"), keywords: ["greeting", "name", "挨拶", "名前"]),
        SettingsSearchEntry(id: "start-search", category: .startPage, title: L10n.tr("Search field"), keywords: ["search", "start page", "検索", "スタートページ"]),
        SettingsSearchEntry(id: "quick-links", category: .startPage, title: L10n.tr("Quick links"), keywords: ["quick", "links", "bookmarks", "shortcuts", "クイックリンク", "リンク", "ブックマーク"]),
        SettingsSearchEntry(id: "quick-links-source", category: .startPage, title: L10n.tr("Quick links source"), keywords: ["bookmarks", "custom", "クイックリンク", "ブックマーク", "カスタム"]),
        SettingsSearchEntry(id: "recent-history", category: .startPage, title: L10n.tr("Recent history"), keywords: ["recent", "history", "最近", "履歴"]),

        SettingsSearchEntry(id: "cat-search", category: .search, title: L10n.tr("Search"), keywords: ["search", "engine", "検索", "エンジン"]),
        SettingsSearchEntry(id: "search-engine", category: .search, title: L10n.tr("Search engine"), keywords: ["google", "duckduckgo", "bing", "yahoo", "brave", "startpage", "ecosia", "検索エンジン"]),
        SettingsSearchEntry(id: "custom-search-url", category: .search, title: L10n.tr("Custom search URL"), keywords: ["custom search", "url", "カスタム検索", "検索url"]),

        SettingsSearchEntry(id: "cat-performance", category: .performance, title: L10n.tr("Performance"), keywords: ["performance", "memory", "パフォーマンス", "メモリ"]),
        SettingsSearchEntry(id: "discard-tabs", category: .performance, title: L10n.tr("Discard inactive tabs"), keywords: ["discard", "memory", "performance", "tabs", "破棄", "メモリ", "タブ"]),
        SettingsSearchEntry(id: "discard-delay", category: .performance, title: L10n.tr("Discard delay"), keywords: ["delay", "timeout", "discard", "遅延", "時間"]),

        SettingsSearchEntry(id: "cat-content", category: .content, title: L10n.tr("Content"), keywords: ["content", "ads", "userscripts", "privacy", "コンテンツ", "広告", "スクリプト"]),
        SettingsSearchEntry(id: "adblock", category: .content, title: L10n.tr("Ad & tracker blocking"), keywords: ["ad", "ads", "tracker", "block", "privacy", "広告", "トラッカー", "ブロック"]),
        SettingsSearchEntry(id: "userscripts", category: .content, title: L10n.tr("Userscripts"), keywords: ["userscript", "script", "extension", "ユーザースクリプト", "スクリプト"]),
        SettingsSearchEntry(id: "userscripts-folder", category: .content, title: L10n.tr("Userscripts folder"), keywords: ["folder", "userscripts", "files", "フォルダ", "ユーザースクリプト"]),

        SettingsSearchEntry(id: "cat-network", category: .network, title: L10n.tr("Network"), keywords: ["network", "dns", "doh", "privacy", "ネットワーク", "DNS", "プライバシー"]),
        SettingsSearchEntry(id: "dns-enabled", category: .network, title: L10n.tr("Use custom DNS"), keywords: ["dns", "custom", "8.8.8.8", "1.1.1.1", "DNS", "カスタム"]),
        SettingsSearchEntry(id: "dns-method", category: .network, title: L10n.tr("DNS method"), keywords: ["dns", "plain", "doh", "method", "DNS", "方式", "通常"]),
        SettingsSearchEntry(id: "dns-server", category: .network, title: L10n.tr("DNS server IP"), keywords: ["dns", "server", "ip", "8.8.8.8", "1.1.1.1", "DNS", "サーバー", "IP"]),
        SettingsSearchEntry(id: "doh-url", category: .network, title: L10n.tr("DoH URL"), keywords: ["doh", "dns over https", "url", "server", "DNS", "サーバー"]),
        SettingsSearchEntry(id: "dns-fallback", category: .network, title: L10n.tr("Fall back to system DNS"), keywords: ["fallback", "system", "dns", "フォールバック", "システム"]),

        SettingsSearchEntry(id: "cat-notifications", category: .notifications, title: L10n.tr("Notifications"), keywords: ["notifications", "banner", "alert", "通知", "バナー"]),
        SettingsSearchEntry(id: "notification-enabled", category: .notifications, title: L10n.tr("Show notifications"), keywords: ["notifications", "enable", "banner", "通知", "表示"]),
        SettingsSearchEntry(id: "notification-position", category: .notifications, title: L10n.tr("Position"), keywords: ["position", "placement", "corner", "位置", "場所", "隅"]),
        SettingsSearchEntry(id: "restore-prompt", category: .notifications, title: L10n.tr("Show restore card on launch"), keywords: ["restore", "session", "tabs", "復元", "セッション", "タブ"]),
        SettingsSearchEntry(id: "restore-auto-hide", category: .notifications, title: L10n.tr("Hide restore card automatically"), keywords: ["restore", "auto hide", "delay", "復元", "自動", "非表示"]),
        SettingsSearchEntry(id: "update-banner", category: .notifications, title: L10n.tr("Show update card"), keywords: ["update", "banner", "アップデート", "更新", "通知"]),
        SettingsSearchEntry(id: "update-auto-hide", category: .notifications, title: L10n.tr("Hide update card automatically"), keywords: ["update", "auto hide", "delay", "アップデート", "自動", "非表示"]),

        SettingsSearchEntry(id: "cat-advanced", category: .advanced, title: L10n.tr("Advanced"), keywords: ["advanced", "user agent", "files", "詳細", "上級者"]),
        SettingsSearchEntry(id: "updates", category: .advanced, title: L10n.tr("Updates"), keywords: ["update", "updates", "github", "release", "アップデート", "更新"]),
        SettingsSearchEntry(id: "update-repository", category: .advanced, title: L10n.tr("GitHub repository"), keywords: ["github", "repository", "owner", "repo", "リポジトリ"]),
        SettingsSearchEntry(id: "user-agent", category: .advanced, title: L10n.tr("Custom user agent"), keywords: ["user agent", "ua", "agent", "ユーザーエージェント"]),
        SettingsSearchEntry(id: "settings-folder", category: .advanced, title: L10n.tr("Settings folder"), keywords: ["folder", "settings", "files", "フォルダ", "設定"])
    ]

    static func matches(_ query: String) -> [SettingsSearchEntry] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        let normalized = trimmed.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: .current)
        let terms = normalized.split(separator: " ").map(String.init)
        return entries.filter { entry in
            let haystack = ([entry.title, entry.category.title] + entry.keywords)
                .joined(separator: " ")
                .folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: .current)
            return terms.allSatisfy { haystack.contains($0) }
        }
    }
}
