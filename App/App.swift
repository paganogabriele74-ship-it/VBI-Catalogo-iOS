import SwiftUI
import WebKit
import UIKit

@main
struct VBICatalogoApp: App {
    var body: some Scene {
        WindowGroup { NativeShell() }
    }
}

final class CatalogState: ObservableObject {
    weak var web: WKWebView?
    @Published var nativeNav = false
    @Published var loading = true
    @Published var selected = "Home"
    func choose(_ name: String) {
        UISelectionFeedbackGenerator().selectionChanged()
        web?.evaluateJavaScript("window.__vbiSelect && window.__vbiSelect(" + String(reflecting: name) + ")") { result, _ in
            if (result as? Bool) == true { self.selected = name }
            else { self.nativeNav = false; self.web?.evaluateJavaScript("window.__vbiRestore && window.__vbiRestore()") }
        }
    }
}

struct NativeShell: View {
    @StateObject private var state = CatalogState()
    let tabs = [("Home","house"),("Carrello","cart"),("Categorie","square.grid.2x2"),("Contattaci","phone")]
    var body: some View {
        CatalogView(state: state)
            .overlay(alignment: .top) {
                if state.loading { ProgressView().padding(12).background(.regularMaterial, in: Capsule()).padding() }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if state.nativeNav {
                    HStack(spacing: 0) {
                        ForEach(tabs, id: \.0) { tab in
                            Button { state.choose(tab.0) } label: {
                                VStack(spacing: 4) {
                                    Image(systemName: tab.1).font(.system(size: 21, weight: .semibold))
                                    Text(tab.0).font(.caption2)
                                }.foregroundStyle(state.selected == tab.0 ? Color.green : Color.primary)
                                 .frame(maxWidth: .infinity).padding(.vertical, 10)
                            }.buttonStyle(.plain)
                        }
                        if let url = state.web?.url {
                            ShareLink(item: url) { Image(systemName: "square.and.arrow.up").font(.system(size: 20)).padding(12) }
                        }
                    }.padding(.horizontal, 8)
                    .modifier(GlassBar()).padding(.horizontal, 12).padding(.bottom, 4)
                }
            }
            .background(Color(uiColor: .systemBackground))
    }
}
struct GlassBar: ViewModifier {
    @ViewBuilder func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: Capsule())
        } else {
            content.background(.regularMaterial, in: Capsule())
        }
    }
}

struct CatalogView: UIViewRepresentable {
    @ObservedObject var state: CatalogState
    let home = URL(string: "https://vbi-smart-catalog.vercel.app")!
    func makeCoordinator() -> Coordinator { Coordinator(state: state) }
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.userContentController.add(context.coordinator, name: "vbiNative")
        config.userContentController.addUserScript(WKUserScript(source: Self.bridge, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        let web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = context.coordinator
        web.uiDelegate = context.coordinator
        web.allowsBackForwardNavigationGestures = true
        web.scrollView.refreshControl = UIRefreshControl()
        web.scrollView.refreshControl?.addTarget(context.coordinator, action: #selector(Coordinator.refresh(_:)), for: .valueChanged)
        context.coordinator.web = web
        state.web = web
        web.load(URLRequest(url: home))
        return web
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
    static let bridge = #"""
    (() => {
      const names = ['Home','Carrello','Categorie','Contattaci'];
      let bar = null, controls = [], disabled = false, previous = '';
      const send = (value) => window.webkit.messageHandlers.vbiNative.postMessage(value);
      const label = e => (e.getAttribute('aria-label') || e.getAttribute('title') || e.innerText || '').trim().toLowerCase();
      function scan() {
        if (disabled) return;
        const candidates = [...document.querySelectorAll('nav,[role=navigation],footer,div')].filter(e => {
          const s = getComputedStyle(e), r = e.getBoundingClientRect();
          return (s.position === 'fixed' || s.position === 'sticky') && r.height > 0 && r.height < 160 && r.bottom >= innerHeight - 100;
        });
        for (const e of candidates) {
          const buttons = [...e.querySelectorAll('button,a,[role=button]')];
          const matches = names.map(n => buttons.find(b => label(b) === n.toLowerCase() || label(b).startsWith(n.toLowerCase() + ' ')));
          if (matches.every(Boolean)) {
            if (bar !== e) {
              if (bar) bar.style.display = previous;
              bar = e; previous = e.style.display; controls = matches;
              e.style.display = 'none'; send('ready');
            }
            return;
          }
        }
        if (bar && !bar.isConnected) { bar = null; controls = []; send('missing'); }
      }
      window.__vbiSelect = name => {
        const b = controls[names.indexOf(name)];
        if (!b || !b.isConnected) return false;
        b.click(); return true;
      };
      window.__vbiRestore = () => { disabled = true; if (bar) bar.style.display = previous; send('missing'); };
      document.addEventListener('click', e => {
        const b = e.target.closest('button');
        if (b && /aggiungi.*carrello/i.test(label(b))) send('haptic');
      }, true);
      let scheduled = false;
      new MutationObserver(() => { if (!scheduled) { scheduled = true; requestAnimationFrame(() => { scheduled = false; scan(); }); } }).observe(document.documentElement,{childList:true,subtree:true});
      scan();
    })();
    """#
    class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
        let state: CatalogState
        init(state: CatalogState) { self.state = state }
        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.frameInfo.isMainFrame, message.frameInfo.securityOrigin.host == "vbi-smart-catalog.vercel.app", let value = message.body as? String else { return }
            if value == "ready" { state.nativeNav = true }
            if value == "missing" { state.nativeNav = false }
            if value == "haptic" { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
        }
        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            state.loading = true; state.nativeNav = false
        }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { state.loading = false }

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
            state.loading = false; state.nativeNav = false
            webView.loadHTMLString("<html><meta name='viewport' content='width=device-width, initial-scale=1'><body style='font:18px -apple-system;text-align:center;padding:40px'><h2>VBI Catalogo</h2><p>Connessione non disponibile.</p><a href='https://vbi-smart-catalog.vercel.app'>Riprova</a></body></html>", baseURL: nil)
        }
    }
}
