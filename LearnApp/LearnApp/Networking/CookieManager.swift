import Foundation
import WebKit
import UIKit

/// 抖音 Cookie 管理 —— 对应 Android DouyinParamUtils
/// 通过隐藏 WKWebView 加载 www.douyin.com，让抖音页面 JS 种下 ttwid/__ac_nonce/__ac_signature
@MainActor
final class CookieManager: NSObject, WKNavigationDelegate {
    static let shared = CookieManager()
    private override init() { super.init() }

    private static let refreshInterval: TimeInterval = 2_592_000_000  // 30 天

    private var webView: WKWebView?
    private var continuation: CheckedContinuation<Bool, Never>?
    private var finished = false

    private static let keys = ["ttwid", "__ac_nonce", "__ac_signature"]

    /// 拼好的 Cookie header（为空表示尚未获取或已失效）
    var cookieHeader: String? {
        let d = UserDefaults.standard
        var pairs: [String] = []
        var valid = true
        for k in Self.keys {
            guard let v = d.string(forKey: k), !v.isEmpty else { valid = false; break }
            pairs.append("\(k)=\(v)")
        }
        return valid ? pairs.joined(separator: "; ") : nil
    }

    private var isExpired: Bool {
        let last = UserDefaults.standard.double(forKey: "last_refresh")
        return (Date().timeIntervalSince1970 - last) > Self.refreshInterval
    }

    /// 确保 cookie 可用；失败返回 false
    func ensureCookie(force: Bool = false) async -> Bool {
        if !force, cookieHeader != nil, !isExpired { return true }
        return await withCheckedContinuation { cont in
            finished = false
            continuation = cont
            loadPage(force: force)
        }
    }

    private func loadPage(force: Bool) {
        let store = WKWebsiteDataStore.default()
        if force {
            store.httpCookieStore.getAllCookies { cookies in
                for c in cookies where Self.keys.contains(c.name) {
                    store.httpCookieStore.delete(c)
                }
            }
        }

        let config = WKWebViewConfiguration()
        let wv = WKWebView(frame: .zero, configuration: config)
        wv.customUserAgent = Douyin.userAgent
        wv.navigationDelegate = self
        wv.isHidden = true
        webView = wv

        // 挂到 window 上，确保真正加载执行 JS
        if let window = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene }).first?.windows.first {
            window.rootViewController?.view.addSubview(wv)
        }

        // 20 秒超时（与 Android 端一致）
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 20_000_000_000)
            self?.finish(success: false)
        }

        wv.load(URLRequest(url: URL(string: "https://www.douyin.com")!))
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        extractCookies()
    }

    private func extractCookies() {
        let store = WKWebsiteDataStore.default()
        store.httpCookieStore.getAllCookies { [weak self] cookies in
            let dict = Dictionary(uniqueKeysWithValues: cookies.map { ($0.name, $0.value) })
            let d = UserDefaults.standard
            var ok = true
            for k in Self.keys {
                guard let v = dict[k], !v.isEmpty else { ok = false; continue }
                d.set(v, forKey: k)
            }
            if ok { d.set(Date().timeIntervalSince1970, forKey: "last_refresh") }
            Task { @MainActor in self?.finish(success: ok) }
        }
    }

    private func finish(success: Bool) {
        guard !finished else { return }
        finished = true
        webView?.stopLoading()
        webView?.removeFromSuperview()
        webView = nil
        continuation?.resume(returning: success)
        continuation = nil
    }
}
