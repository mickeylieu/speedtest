import SwiftUI
import WebKit

/// Hosts the bundled web app.
///
/// The web app is the product — nothing here rebuilds its UI. This wrapper only adds
/// the two things a web page cannot do on iOS: hand a finished PDF to AirPrint or the
/// share sheet, and guarantee that nothing ever reaches for the network.
struct WebView: UIViewRepresentable {

    /// Replaces the browser's print dialog, which WKWebView does not have. The page
    /// exposes `window.__ttm.exportPdf`, which builds the same PDF the export button
    /// makes and ships it to the native side.
    private static let printOverride = """
    (function () {
      window.print = function () {
        if (window.__ttm && window.__ttm.exportPdf) {
          window.__ttm.exportPdf('print');
        }
      };
    })();
    """

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let controller = WKUserContentController()
        controller.add(context.coordinator, name: PDFBridge.messageHandlerName)
        controller.addUserScript(
            WKUserScript(source: Self.printOverride,
                         injectionTime: .atDocumentStart,
                         forMainFrameOnly: true)
        )

        let configuration = WKWebViewConfiguration()
        configuration.userContentController = controller
        // Nothing is fetched, so there is nothing worth persisting between launches.
        configuration.websiteDataStore = .nonPersistent()

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = UIColor(named: "PaperBackground")
        webView.scrollView.backgroundColor = .clear
        // The page handles the notch and home indicator itself with
        // env(safe-area-inset-*), so UIKit must not inset the content as well.
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        #if DEBUG
        if #available(iOS 16.4, *) {
            webView.isInspectable = true
        }
        #endif

        guard let index = Bundle.main.url(forResource: "index",
                                          withExtension: "html",
                                          subdirectory: "Web") else {
            assertionFailure("Web/index.html is missing from the app bundle")
            return webView
        }
        // Read access covers the whole Web folder so fonts/ and vendor/ resolve too.
        webView.loadFileURL(index, allowingReadAccessTo: index.deletingLastPathComponent())
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
        webView.configuration.userContentController
            .removeScriptMessageHandler(forName: PDFBridge.messageHandlerName)
    }

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        private let bridge = PDFBridge()

        override init() {
            super.init()
            bridge.onReady = { url, intent in
                PDFPresenter.present(url, intent: intent)
            }
            bridge.onError = { error in
                PDFPresenter.showError(error)
            }
        }

        func userContentController(_ controller: WKUserContentController,
                                   didReceive message: WKScriptMessage) {
            guard message.name == PDFBridge.messageHandlerName else { return }
            bridge.handle(message.body)
        }

        /// The app is entirely offline. Refusing every non-file navigation makes that a
        /// property of the app rather than a promise about the page's contents.
        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            let scheme = navigationAction.request.url?.scheme?.lowercased()
            decisionHandler(scheme == "file" || scheme == "about" ? .allow : .cancel)
        }
    }
}
