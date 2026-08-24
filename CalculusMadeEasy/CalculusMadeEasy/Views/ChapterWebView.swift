import SwiftUI
import WebKit
import UIKit

struct ChapterWebView: UIViewRepresentable {
    let chapter: Chapter
    var anchor: String?
    var onOpenURL: (URL) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onOpenURL: onOpenURL)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.defaultWebpagePreferences.preferredContentMode = .mobile
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = false
        webView.isOpaque = false
        webView.backgroundColor = UIColor(named: "ReaderBackground") ?? UIColor(red: 0.97, green: 0.95, blue: 0.92, alpha: 1)
        context.coordinator.load(chapter: chapter, anchor: anchor, into: webView)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.onOpenURL = onOpenURL
        if context.coordinator.loadedChapterID != chapter.id {
            context.coordinator.load(chapter: chapter, anchor: anchor, into: webView)
        } else if let anchor, context.coordinator.loadedAnchor != anchor {
            context.coordinator.scroll(to: anchor, in: webView)
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var onOpenURL: (URL) -> Void
        var loadedChapterID: String?
        var loadedAnchor: String?
        private var pendingAnchor: String?

        init(onOpenURL: @escaping (URL) -> Void) {
            self.onOpenURL = onOpenURL
        }

        func load(chapter: Chapter, anchor: String?, into webView: WKWebView) {
            loadedChapterID = chapter.id
            loadedAnchor = nil
            pendingAnchor = anchor
            guard let url = BundleResources.chapterHTML(id: chapter.id) else {
                let fallback = "<html><body style='font-family:-apple-system;padding:24px'>Missing \(chapter.id).html</body></html>"
                webView.loadHTMLString(fallback, baseURL: nil)
                return
            }
            webView.loadFileURL(url, allowingReadAccessTo: BundleResources.bookRoot())
        }

        func scroll(to anchor: String, in webView: WKWebView) {
            loadedAnchor = anchor
            let js = """
            (function() {
              var el = document.getElementById(\(jsString(anchor))) || document.getElementsByName(\(jsString(anchor)))[0];
              if (el) { el.scrollIntoView({behavior: 'smooth', block: 'start'}); }
            })();
            """
            webView.evaluateJavaScript(js, completionHandler: nil)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            if let pendingAnchor {
                scroll(to: pendingAnchor, in: webView)
                self.pendingAnchor = nil
            }
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }
            if url.scheme == "cme" {
                DispatchQueue.main.async { self.onOpenURL(url) }
                decisionHandler(.cancel)
                return
            }
            if url.isFileURL {
                if navigationAction.navigationType == .linkActivated,
                   url.pathExtension == "html" {
                    let id = url.deletingPathExtension().lastPathComponent
                    if BookLibrary.chapter(id: id) != nil {
                        var spec = "cme://chapter/\(id)"
                        if let fragment = url.fragment {
                            spec += "#\(fragment)"
                        }
                        if let open = URL(string: spec) {
                            DispatchQueue.main.async { self.onOpenURL(open) }
                            decisionHandler(.cancel)
                            return
                        }
                    }
                }
                decisionHandler(.allow)
                return
            }
            if url.scheme == "about" {
                decisionHandler(.allow)
                return
            }
            if url.scheme == "http" || url.scheme == "https" {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.cancel)
        }

        private func jsString(_ value: String) -> String {
            let escaped = value
                .replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "\"", with: "\\\"")
            return "\"\(escaped)\""
        }
    }
}
