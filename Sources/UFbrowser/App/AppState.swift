import Foundation
import AppKit
import SwiftUI
import WebKit

@MainActor
final class AppState: ObservableObject {
    let data = BrowserData()
    let downloads = DownloadManager()

    @Published var tabs: [BrowserTab] = [] {
        didSet { scheduleSessionSave() }
    }
    @Published var selectedTabID: UUID? {
        didSet { scheduleSessionSave() }
    }
    @Published var addressText: String = ""
    @Published var showSidebar: Bool = false
    @Published var sidebarSection: SidebarSection = .bookmarks
    @Published var panelSection: PanelSection = .tabs
    @Published var focusOmniboxToken: Int = 0
    @Published var bookmarkedURLs: Set<String> = []
    @Published var dnsProxyPort: UInt16?
    @Published var dnsError: String?
    @Published private(set) var pendingRestore: SessionSnapshot?
    @Published private(set) var isRestoreBannerVisible = false

    var isEditingAddress = false

    private var discardWork: [UUID: DispatchWorkItem] = [:]
    private var sessionSaveWork: DispatchWorkItem?
    private var isRestoringSession = false
    private var hasUserActedSinceRestorePrompt = false
    private var closedTabs: [ClosedTab] = []
    private var terminationObserver: NSObjectProtocol?

    private struct ClosedTab {
        let url: URL?
        let title: String
    }

    lazy var factory: WebViewFactory = {
        let factory = WebViewFactory(data: data, downloads: downloads)
        factory.onOpenNewTab = { [weak self] url, isPrivate in
            self?.newTab(url: url, isPrivate: isPrivate)
        }
        factory.onTabChanged = { [weak self] tab in
            guard let self else { return }
            if tab.id == self.selectedTabID, !self.isEditingAddress {
                self.addressText = tab.url?.absoluteString ?? ""
            }
            self.scheduleSessionSave()
        }
        return factory
    }()

    init() {
        sidebarSection = data.settings.layout.librarySection
        bookmarkedURLs = Set(data.bookmarks.map { $0.urlString })
        dnsProxyPort = DNSProxyService.shared.start(settings: data.settings.dns)
        dnsError = DNSProxyService.shared.error
        ContentBlockerService.shared.load { [weak self] in
            self?.applyBlockerToAllTabs()
        }
        pendingRestore = SessionStore.load()
        isRestoreBannerVisible = pendingRestore != nil
            && data.settings.notifications.enabled
            && data.settings.notifications.showRestorePrompt
        openInitialTab()
        terminationObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.saveSessionNow()
            }
        }
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            guard let self else { return }
            UpdateChecker.shared.autoCheckIfNeeded(
                repository: self.data.settings.updates.repository,
                enabled: self.data.settings.updates.autoCheck
            )
        }
    }

    var isSidebarLayout: Bool {
        data.settings.layout.tabLayout == .sidebar
    }

    func togglePanelSection() {
        if isSidebarLayout {
            if case .tabs = panelSection {
                panelSection = .library(sidebarSection)
            } else {
                panelSection = .tabs
            }
        } else {
            showSidebar.toggle()
        }
    }

    func selectPanelSection(_ section: PanelSection) {
        panelSection = section
        if case .library(let library) = section {
            sidebarSection = library
            data.settings.layout.librarySection = library
        }
    }

    var selectedTab: BrowserTab? {
        tabs.first { $0.id == selectedTabID }
    }

    @discardableResult
    func newTab(url: URL? = nil, isPrivate: Bool = false) -> BrowserTab {
        hasUserActedSinceRestorePrompt = true
        let tab = BrowserTab(url: url, isPrivate: isPrivate)
        tabs.append(tab)
        select(tab)
        if let url {
            load(url, in: tab)
        } else if !isPrivate {
            apply(behavior: data.settings.newTabBehavior, to: tab)
        }
        return tab
    }

    func newPrivateTab() {
        newTab(isPrivate: true)
    }

    private func openInitialTab() {
        let tab = BrowserTab()
        tabs.append(tab)
        select(tab)
        apply(behavior: data.settings.startupBehavior, to: tab)
    }

    private func apply(behavior: NewTabBehavior, to tab: BrowserTab) {
        switch behavior {
        case .startPage:
            break
        case .homepage:
            if let url = data.settings.normalizedHomepageURL {
                load(url, in: tab)
            }
        case .blank:
            if let url = URL(string: "about:blank") {
                load(url, in: tab)
            }
        }
    }

    func restorePreviousSession() {
        guard let snapshot = pendingRestore else { return }
        pendingRestore = nil
        isRestoreBannerVisible = false
        hasUserActedSinceRestorePrompt = true
        sessionSaveWork?.cancel()
        isRestoringSession = true

        if tabs.count == 1,
           let current = tabs.first,
           current.kind == .web,
           !current.isPrivate,
           current.webView == nil {
            factory.discard(current)
            tabs.removeAll { $0.id == current.id }
            selectedTabID = nil
        }

        var restored: [BrowserTab] = []
        for entry in snapshot.tabs {
            let url = restorableURL(from: entry.urlString)
            let tab = BrowserTab(url: url)
            tab.title = entry.title
            if let url {
                tab.pendingURL = url
            }
            tabs.append(tab)
            restored.append(tab)
        }

        if restored.isEmpty {
            isRestoringSession = false
            openInitialTab()
            saveSessionNow()
            return
        }

        let index = min(max(snapshot.selectedIndex, 0), restored.count - 1)
        select(restored[index])

        isRestoringSession = false
        saveSessionNow()
    }

    func dismissRestorePrompt() {
        guard pendingRestore != nil else { return }
        pendingRestore = nil
        isRestoreBannerVisible = false
        hasUserActedSinceRestorePrompt = true
        sessionSaveWork?.cancel()
        saveSessionNow()
    }

    func hideRestoreBanner() {
        guard pendingRestore != nil else { return }
        isRestoreBannerVisible = false
    }

    func presentRestoreBannerIfNeeded() {
        guard pendingRestore != nil,
              data.settings.notifications.enabled,
              data.settings.notifications.showRestorePrompt
        else {
            return
        }
        isRestoreBannerVisible = true
    }

    func reopenClosedTab() {
        guard let closed = closedTabs.popLast() else { return }
        hasUserActedSinceRestorePrompt = true
        let tab = BrowserTab(url: closed.url)
        tab.title = closed.title
        tabs.append(tab)
        select(tab)
    }

    private func restorableURL(from value: String?) -> URL? {
        guard let value, !value.isEmpty, let url = URL(string: value) else { return nil }
        guard let scheme = url.scheme?.lowercased(),
              ["http", "https", "file", "data", "about"].contains(scheme)
        else {
            return nil
        }
        return url
    }

    func openSettingsTab() {
        hasUserActedSinceRestorePrompt = true
        if let existing = tabs.first(where: { $0.kind == .settings }) {
            select(existing)
            return
        }

        let tab = BrowserTab(kind: .settings)
        if let selectedID = selectedTabID,
           let index = tabs.firstIndex(where: { $0.id == selectedID }) {
            tabs.insert(tab, at: index + 1)
        } else {
            tabs.append(tab)
        }
        select(tab)
    }

    func closeSettingsTab() {
        if let tab = tabs.first(where: { $0.kind == .settings }) {
            closeTab(tab)
        }
    }

    var isSettingsTabSelected: Bool {
        selectedTab?.kind == .settings
    }

    func closeTab(_ tab: BrowserTab) {
        cancelDiscard(tab)
        guard let index = tabs.firstIndex(where: { $0.id == tab.id }) else { return }
        hasUserActedSinceRestorePrompt = true
        if tab.kind == .web && !tab.isPrivate {
            closedTabs.append(ClosedTab(url: tab.url, title: tab.title))
            if closedTabs.count > 20 {
                closedTabs.removeFirst(closedTabs.count - 20)
            }
        }
        let wasSelected = tab.id == selectedTabID
        tabs.remove(at: index)
        factory.discard(tab)

        if tabs.isEmpty {
            newTab()
            return
        }
        if wasSelected {
            let next = tabs[min(index, tabs.count - 1)]
            select(next)
        }
    }

    func closeSelectedTab() {
        if let tab = selectedTab {
            closeTab(tab)
        }
    }

    func select(_ tab: BrowserTab) {
        selectedTabID = tab.id
        tab.lastActivated = Date()
        addressText = tab.url?.absoluteString ?? ""
        cancelDiscard(tab)
        scheduleDiscards(except: tab)
    }

    func selectTab(at index: Int) {
        guard tabs.indices.contains(index) else { return }
        select(tabs[index])
    }

    func nextTab() {
        guard let id = selectedTabID, let index = tabs.firstIndex(where: { $0.id == id }), !tabs.isEmpty else { return }
        select(tabs[(index + 1) % tabs.count])
    }

    func previousTab() {
        guard let id = selectedTabID, let index = tabs.firstIndex(where: { $0.id == id }), !tabs.isEmpty else { return }
        select(tabs[(index - 1 + tabs.count) % tabs.count])
    }

    func navigate(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let tab = selectedTab else { return }
        hasUserActedSinceRestorePrompt = true

        let url: URL?
        if let direct = URL(string: trimmed),
           let scheme = direct.scheme?.lowercased(),
           ["http", "https", "file", "about", "data"].contains(scheme) {
            url = direct
        } else if trimmed.contains(".") && !trimmed.contains(" ") {
            url = URL(string: "https://" + trimmed)
        } else {
            url = data.settings.searchURL(for: trimmed)
        }

        guard let target = url else { return }
        load(target, in: tab)
    }

    func load(_ url: URL, in tab: BrowserTab) {
        if tab.kind == .settings {
            tab.kind = .web
            tab.title = url.host ?? ""
        }
        tab.url = url
        tab.pendingURL = url
        tab.isDiscarded = false
        if let webView = tab.webView {
            webView.load(URLRequest(url: url))
        }
        if tab.id == selectedTabID {
            addressText = url.absoluteString
        }
        scheduleSessionSave()
    }

    func goBack() {
        selectedTab?.webView?.goBack()
    }

    func goForward() {
        selectedTab?.webView?.goForward()
    }

    func reload() {
        selectedTab?.webView?.reload()
    }

    func stopLoading() {
        selectedTab?.webView?.stopLoading()
    }

    func focusOmnibox() {
        focusOmniboxToken += 1
    }

    func toggleBookmark() {
        guard let tab = selectedTab, let url = tab.url else { return }
        data.toggleBookmark(url: url, title: tab.title)
        if data.bookmarks.contains(where: { $0.urlString == url.absoluteString }) {
            bookmarkedURLs.insert(url.absoluteString)
        } else {
            bookmarkedURLs.remove(url.absoluteString)
        }
    }

    func isCurrentBookmarked() -> Bool {
        guard let url = selectedTab?.url else { return false }
        return bookmarkedURLs.contains(url.absoluteString)
    }

    func removeBookmark(_ bookmark: Bookmark) {
        data.removeBookmark(bookmark)
        bookmarkedURLs.remove(bookmark.urlString)
    }

    func clearBookmarks() {
        data.clearBookmarks()
        bookmarkedURLs.removeAll()
    }

    func openInCurrentTab(_ urlString: String) {
        guard let url = URL(string: urlString) else { return }
        hasUserActedSinceRestorePrompt = true
        if let tab = selectedTab {
            load(url, in: tab)
        } else {
            newTab(url: url)
        }
    }

    func applyBlockerToAllTabs() {
        guard let ruleList = ContentBlockerService.shared.ruleList else { return }
        for tab in tabs {
            tab.webView?.configuration.userContentController.add(ruleList)
        }
    }

    func applyDefaultZoomToAllTabs() {
        for tab in tabs {
            tab.webView?.pageZoom = CGFloat(data.settings.defaultZoom)
        }
    }

    func applyDNSSettings() {
        dnsProxyPort = DNSProxyService.shared.start(settings: data.settings.dns)
        dnsError = DNSProxyService.shared.error
        DNSProxyService.shared.apply(to: .default())
        for tab in tabs {
            if let store = tab.webView?.configuration.websiteDataStore {
                DNSProxyService.shared.apply(to: store)
            }
        }
    }

    func checkForUpdates() {
        UpdateChecker.shared.check(repository: data.settings.updates.repository)
    }

    func applyLanguage(_ language: AppLanguage) {
        let defaults = UserDefaults.standard
        if let languages = language.appleLanguages {
            defaults.set(languages, forKey: "AppleLanguages")
        } else {
            defaults.removeObject(forKey: "AppleLanguages")
        }
        if let locale = language.appleLocale {
            defaults.set(locale, forKey: "AppleLocale")
        } else {
            defaults.removeObject(forKey: "AppleLocale")
        }
    }

    func restartApp() {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        task.arguments = ["-n", Bundle.main.bundleURL.path]
        try? task.run()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            NSApp.terminate(nil)
        }
    }

    private func scheduleSessionSave() {
        guard canSaveSession else { return }
        sessionSaveWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                self?.saveSessionNow()
            }
        }
        sessionSaveWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
    }

    private var canSaveSession: Bool {
        !isRestoringSession && (pendingRestore == nil || hasUserActedSinceRestorePrompt)
    }

    private func saveSessionNow() {
        guard canSaveSession else { return }
        let webTabs = tabs.filter { $0.kind == .web && !$0.isPrivate }
        let selectedIndex = webTabs.firstIndex { $0.id == selectedTabID } ?? 0
        let safeIndex = webTabs.isEmpty ? 0 : min(max(selectedIndex, 0), webTabs.count - 1)
        let snapshot = SessionSnapshot(
            tabs: webTabs.map { SessionTab(urlString: $0.url?.absoluteString, title: $0.title) },
            selectedIndex: safeIndex
        )
        SessionStore.save(snapshot)
    }

    private func scheduleDiscards(except active: BrowserTab) {
        guard data.settings.discardDelay > 0 else { return }
        let delay = max(10, data.settings.discardDelay)
        for tab in tabs where tab.id != active.id && tab.webView != nil {
            cancelDiscard(tab)
            let work = DispatchWorkItem { [weak self, weak tab] in
                guard let self, let tab else { return }
                if tab.id != self.selectedTabID {
                    self.factory.discard(tab)
                }
            }
            discardWork[tab.id] = work
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
        }
    }

    private func cancelDiscard(_ tab: BrowserTab) {
        discardWork[tab.id]?.cancel()
        discardWork[tab.id] = nil
    }
}
