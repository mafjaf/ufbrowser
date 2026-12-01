import SwiftUI
import WebKit

struct WebViewContainer: NSViewRepresentable {
    @ObservedObject var tab: BrowserTab
    let factory: WebViewFactory

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> WKWebView {
        factory.makeWebView(for: tab)
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {
    }

    static func dismantleNSView(_ nsView: WKWebView, coordinator: Coordinator) {
        nsView.removeFromSuperview()
    }

    final class Coordinator {
    }
}
