import SwiftUI
import WebKit

/// Renders HTML that may contain TeX (`$...$`, `\[...\]`, `align*`) with bundled KaTeX.
struct MathHTMLView: UIViewRepresentable {
    let htmlFragment: String
    var onHeightChange: ((CGFloat) -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator(onHeightChange: onHeightChange)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.defaultWebpagePreferences.preferredContentMode = .mobile
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.navigationDelegate = context.coordinator
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.onHeightChange = onHeightChange
        let page = Self.wrap(htmlFragment)
        webView.loadHTMLString(page, baseURL: BundleResources.bookRoot())
    }

    static func wrap(_ fragment: String) -> String {
        """
        <!DOCTYPE html>
        <html>
        <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <link rel="stylesheet" href="KaTeX/katex.min.css">
        <style>
          :root { color-scheme: light dark; }
          html, body { margin: 0; padding: 0; background: transparent; }
          body {
            font: 17px/1.5 -apple-system, "Iowan Old Style", "Times New Roman", serif;
            color: #1c1915;
            padding: 2px 0 8px;
          }
          @media (prefers-color-scheme: dark) {
            body { color: #f3ece1; }
          }
          p { margin: 0.55em 0; }
        </style>
        </head>
        <body>
        \(fragment)
        <script src="KaTeX/katex.min.js"></script>
        <script src="KaTeX/auto-render.min.js"></script>
        <script>
          document.addEventListener("DOMContentLoaded", function() {
            renderMathInElement(document.body, {
              delimiters: [
                {left: "$$", right: "$$", display: true},
                {left: "\\\\[", right: "\\\\]", display: true},
                {left: "\\\\begin{align*}", right: "\\\\end{align*}", display: true},
                {left: "\\\\begin{align}", right: "\\\\end{align}", display: true},
                {left: "\\\\begin{gather*}", right: "\\\\end{gather*}", display: true},
                {left: "\\\\begin{gathered}", right: "\\\\end{gathered}", display: true},
                {left: "$", right: "$", display: false},
                {left: "\\\\(", right: "\\\\)", display: false}
              ],
              throwOnError: false
            });
            setTimeout(function() {
              const h = Math.ceil(document.body.scrollHeight);
              if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.height) {
                window.webkit.messageHandlers.height.postMessage(h);
              }
            }, 80);
          });
        </script>
        </body>
        </html>
        """
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        var onHeightChange: ((CGFloat) -> Void)?

        init(onHeightChange: ((CGFloat) -> Void)?) {
            self.onHeightChange = onHeightChange
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            if message.name == "height", let number = message.body as? CGFloat {
                onHeightChange?(number)
            } else if message.name == "height", let number = message.body as? Double {
                onHeightChange?(CGFloat(number))
            } else if message.name == "height", let number = message.body as? Int {
                onHeightChange?(CGFloat(number))
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            webView.evaluateJavaScript("document.body.scrollHeight") { result, _ in
                if let number = result as? CGFloat {
                    self.onHeightChange?(number)
                } else if let number = result as? Double {
                    self.onHeightChange?(CGFloat(number))
                }
            }
        }
    }
}

struct SizingMathHTMLView: View {
    let html: String
    @State private var height: CGFloat = 80

    var body: some View {
        HeightReportingMathHTML(html: html, height: $height)
            .frame(height: max(height, 40))
    }
}

private struct HeightReportingMathHTML: UIViewRepresentable {
    let html: String
    @Binding var height: CGFloat

    func makeCoordinator() -> MathHTMLView.Coordinator {
        MathHTMLView.Coordinator { newHeight in
            DispatchQueue.main.async {
                if abs(height - newHeight) > 1 {
                    height = newHeight
                }
            }
        }
    }

    func makeUIView(context: Context) -> WKWebView {
        let controller = WKUserContentController()
        controller.add(context.coordinator, name: "height")
        let config = WKWebViewConfiguration()
        config.userContentController = controller
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.navigationDelegate = context.coordinator
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        let page = MathHTMLView.wrap(html)
        webView.loadHTMLString(page, baseURL: BundleResources.bookRoot())
    }
}
