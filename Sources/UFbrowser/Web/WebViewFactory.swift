import Foundation
import WebKit
import AppKit

final class WebViewFactory {
    let data: BrowserData
    let downloads: DownloadManager

    var onOpenNewTab: ((URL, Bool) -> Void)?
    var onTabChanged: ((BrowserTab) -> Void)?

    init(data: BrowserData, downloads: DownloadManager) {
        self.data = data
        self.downloads = downloads
    }

    func makeWebView(for tab: BrowserTab) -> WKWebView {
        if let existing = tab.webView {
            existing.removeFromSuperview()
            return existing
        }

        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = tab.isPrivate ? WKWebsiteDataStore.nonPersistent() : WKWebsiteDataStore.default()
        DNSProxyService.shared.apply(to: configuration.websiteDataStore)

        let controller = WKUserContentController()
        if data.settings.enableUserscripts {
            for script in UserscriptManager.shared.scripts() {
                controller.addUserScript(script)
            }
        }
        if data.settings.enableAdBlock, let ruleList = ContentBlockerService.shared.ruleList {
            controller.add(ruleList)
        }
        configuration.userContentController = controller
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = true
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.allowsBackForwardNavigationGestures = true
        webView.allowsMagnification = true
        webView.pageZoom = CGFloat(data.settings.defaultZoom)
        if #available(macOS 13.3, *) {
            webView.isInspectable = false
        }
        if !data.settings.customUserAgent.isEmpty {
            webView.customUserAgent = data.settings.customUserAgent
        }

        let coordinator = TabCoordinator(tab: tab, webView: webView, data: data, downloads: downloads)
        coordinator.onOpenNewTab = onOpenNewTab
        coordinator.onTabChanged = onTabChanged
        webView.navigationDelegate = coordinator
        webView.uiDelegate = coordinator

        tab.coordinator = coordinator
        tab.webView = webView
        tab.isDiscarded = false

        if let target = tab.pendingURL ?? tab.url {
            tab.pendingURL = nil
            webView.load(URLRequest(url: target))
        }

        return webView
    }

    func discard(_ tab: BrowserTab) {
        tab.webView?.stopLoading()
        tab.webView?.navigationDelegate = nil
        tab.webView?.uiDelegate = nil
        tab.webView?.removeFromSuperview()
        tab.webView = nil
        tab.coordinator = nil
        tab.isDiscarded = true
    }
}
