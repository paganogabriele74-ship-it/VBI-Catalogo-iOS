import SwiftUI
import WebKit
import UIKit

@main
struct VBICatalogoApp: App {
    var body: some Scene {
        WindowGroup { CatalogView().background(Color(uiColor: .systemBackground)) }
    }
}

struct CatalogView: UIViewRepresentable {
    let home = URL(string: "https://vbi-smart-catalog.vercel.app")!
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        let web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = context.coordinator
        web.uiDelegate = context.coordinator
        web.allowsBackForwardNavigationGestures = true
        web.scrollView.refreshControl = UIRefreshControl()
        web.scrollView.refreshControl?.addTarget(context.coordinator, action: #selector(Coordinator.refresh(_:)), for: .valueChanged)
        context.coordinator.web = web
        web.load(URLRequest(url: home))
        return web
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
    class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        weak var web: WKWebView?
        @objc func refresh(_ control: UIRefreshControl) { web?.reload(); control.endRefreshing() }
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = action.request.url else { decisionHandler(.cancel); return }
            if url.scheme == "https" && url.host == "vbi-smart-catalog.vercel.app" {
                decisionHandler(.allow)
            } else if ["https", "http", "whatsapp", "mailto", "tel", "maps"].contains(url.scheme ?? "") {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
            } else if ["about", "blob", "data"].contains(url.scheme ?? "") {
                decisionHandler(.allow)
            } else { decisionHandler(.cancel) }
        }
        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if navigationAction.targetFrame == nil { webView.load(navigationAction.request) }
            return nil
        }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            if (error as NSError).code == NSURLErrorCancelled { return }
            webView.loadHTMLString("<html><meta name='viewport' content='width=device-width, initial-scale=1'><body style='font:18px -apple-system;text-align:center;padding:40px'><h2>VBI Catalogo</h2><p>Connessione non disponibile.</p><a href='https://vbi-smart-catalog.vercel.app'>Riprova</a></body></html>", baseURL: nil)
        }
    }
}
