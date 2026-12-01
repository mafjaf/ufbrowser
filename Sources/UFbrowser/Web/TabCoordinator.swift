import Foundation
import WebKit
import AppKit

final class TabCoordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
    weak var tab: BrowserTab?
    private let webView: WKWebView
    private let data: BrowserData
    private let downloads: DownloadManager
    private var observations: [NSKeyValueObservation] = []

    var onOpenNewTab: ((URL, Bool) -> Void)?
    var onTabChanged: ((BrowserTab) -> Void)?

    init(tab: BrowserTab, webView: WKWebView, data: BrowserData, downloads: DownloadManager) {
        self.tab = tab
        self.webView = webView
        self.data = data
        self.downloads = downloads
        super.init()
        observe()
    }

    private func observe() {
        observations.append(webView.observe(\.title, options: [.new]) { [weak self] webView, _ in
            guard let self, let tab = self.tab else { return }
            let title = webView.title ?? ""
            DispatchQueue.main.async {
                if !title.isEmpty {
                    tab.title = title
                }
                self.onTabChanged?(tab)
            }
        })

        observations.append(webView.observe(\.url, options: [.new]) { [weak self] webView, _ in
            guard let self, let tab = self.tab else { return }
            let url = webView.url
            DispatchQueue.main.async {
                if let url {
                    tab.url = url
                }
                tab.isDiscarded = false
                self.onTabChanged?(tab)
            }
        })

        observations.append(webView.observe(\.isLoading, options: [.new]) { [weak self] webView, _ in
            guard let self, let tab = self.tab else { return }
            let isLoading = webView.isLoading
            DispatchQueue.main.async {
                tab.isLoading = isLoading
                self.onTabChanged?(tab)
            }
        })

        observations.append(webView.observe(\.estimatedProgress, options: [.new]) { [weak self] webView, _ in
            guard let self, let tab = self.tab else { return }
            let progress = webView.estimatedProgress
            DispatchQueue.main.async {
                tab.estimatedProgress = progress
            }
        })

        observations.append(webView.observe(\.canGoBack, options: [.new]) { [weak self] webView, _ in
            guard let self, let tab = self.tab else { return }
            let canGoBack = webView.canGoBack
            DispatchQueue.main.async {
                tab.canGoBack = canGoBack
            }
        })

        observations.append(webView.observe(\.canGoForward, options: [.new]) { [weak self] webView, _ in
            guard let self, let tab = self.tab else { return }
            let canGoForward = webView.canGoForward
            DispatchQueue.main.async {
                tab.canGoForward = canGoForward
            }
        })
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        tab?.isLoading = true
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard let tab else { return }
        tab.isLoading = false
        if let url = webView.url {
            tab.url = url
            if !tab.isPrivate {
                data.addHistory(url: url, title: webView.title ?? tab.title)
            }
        }
        onTabChanged?(tab)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        tab?.isLoading = false
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        tab?.isLoading = false
        if let tab {
            onTabChanged?(tab)
        }
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        if navigationAction.shouldPerformDownload {
            decisionHandler(.download)
        } else {
            decisionHandler(.allow)
        }
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationResponse: WKNavigationResponse,
        decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void
    ) {
        if navigationResponse.canShowMIMEType {
            decisionHandler(.allow)
        } else {
            decisionHandler(.download)
        }
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        download.delegate = downloads
    }

    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        download.delegate = downloads
    }

    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if let url = navigationAction.request.url {
            onOpenNewTab?(url, tab?.isPrivate ?? false)
        }
        return nil
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptAlertPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping () -> Void
    ) {
        let alert = NSAlert()
        alert.messageText = message
        alert.addButton(withTitle: L10n.tr("OK"))
        if let window = webView.window {
            alert.beginSheetModal(for: window) { _ in completionHandler() }
        } else {
            alert.runModal()
            completionHandler()
        }
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptConfirmPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (Bool) -> Void
    ) {
        let alert = NSAlert()
        alert.messageText = message
        alert.addButton(withTitle: L10n.tr("OK"))
        alert.addButton(withTitle: L10n.tr("Cancel"))
        if let window = webView.window {
            alert.beginSheetModal(for: window) { response in
                completionHandler(response == .alertFirstButtonReturn)
            }
        } else {
            let response = alert.runModal()
            completionHandler(response == .alertFirstButtonReturn)
        }
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptTextInputPanelWithPrompt prompt: String,
        defaultText: String?,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (String?) -> Void
    ) {
        let alert = NSAlert()
        alert.messageText = prompt
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 260, height: 24))
        field.stringValue = defaultText ?? ""
        alert.accessoryView = field
        alert.addButton(withTitle: L10n.tr("OK"))
        alert.addButton(withTitle: L10n.tr("Cancel"))
        if let window = webView.window {
            alert.beginSheetModal(for: window) { response in
                completionHandler(response == .alertFirstButtonReturn ? field.stringValue : nil)
            }
        } else {
            let response = alert.runModal()
            completionHandler(response == .alertFirstButtonReturn ? field.stringValue : nil)
        }
    }
}
