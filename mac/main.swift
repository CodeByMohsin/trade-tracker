import Cocoa
import WebKit
import UserNotifications

// A thin native window around the live Trading Journal site. The website is not changed by this app.
let siteURL = URL(string: "https://codebymohsin.github.io/trade-tracker/")!
// Pages that may load inside the window (the site itself plus the sign-in and sync services).
// Where new app versions are published (GitHub Releases whose tag starts with "mac-v").
let feedURL = URL(string: "https://api.github.com/repos/CodeByMohsin/trade-tracker/releases?per_page=20")!
let releasesPage = URL(string: "https://github.com/CodeByMohsin/trade-tracker/releases/latest")!
let insideHosts = ["codebymohsin.github.io", "supabase.co", "google.com", "youtube.com", "gstatic.com", "googleapis.com", "googleusercontent.com", "recaptcha.net", "jsdelivr.net"]

final class AppDelegate: NSObject, NSApplicationDelegate, WKNavigationDelegate, WKUIDelegate, WKDownloadDelegate {
    var window: NSWindow!
    var web: WKWebView!
    var downloadTarget: [ObjectIdentifier: URL] = [:]
    var pending: (version: String, zip: URL)?
    var checking = false, prompting = false, promptWhenActive = false
    var updateTimer: Timer?

    func applicationDidFinishLaunching(_ note: Notification) {
        let cfg = WKWebViewConfiguration()
        cfg.websiteDataStore = .default() // keeps your sign-in and notes between launches
        // Sign-in pages treat a bare web view as "not a real browser"; identify as Safari.
        cfg.applicationNameForUserAgent = "Version/17.4 Safari/605.1.15 TradingJournalMac/1.0" // the website hides its "Download the Mac app" link when it sees this

        web = WKWebView(frame: .zero, configuration: cfg)
        web.navigationDelegate = self
        web.uiDelegate = self
        web.allowsBackForwardNavigationGestures = true
        web.underPageBackgroundColor = NSColor(calibratedWhite: 0.05, alpha: 1)

        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1280, height: 860),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable],
                          backing: .buffered, defer: false)
        window.title = "Trading Journal"
        window.backgroundColor = NSColor(calibratedWhite: 0.05, alpha: 1)
        window.contentView = web
        window.minSize = NSSize(width: 420, height: 560)
        window.setFrameAutosaveName("TradeTrackerMain")
        if !window.setFrameUsingName("TradeTrackerMain") { window.center() }
        window.makeKeyAndOrderFront(nil)

        buildMenu()
        // Google's own sign-in button can't run inside an app window (no passkeys, popups break), so switch it off.
        // The page then falls back to its Supabase button, which this app sends to your normal browser.
        let rules = #"[{"trigger":{"url-filter":"accounts\\.google\\.com/gsi/"},"action":{"type":"block"}}]"#
        WKContentRuleListStore.default().compileContentRuleList(forIdentifier: "noGoogleButton", encodedContentRuleList: rules) { list, _ in
            DispatchQueue.main.async {
                if let list = list { self.web.configuration.userContentController.add(list) }
                self.web.load(URLRequest(url: siteURL))
            }
        }
        NSApp.activate(ignoringOtherApps: true)
        startUpdateChecks()
    }

    // MARK: updates
    // Looks for a newer Mac app on GitHub at launch and every few hours. Asks once for permission to send a
    // notification; when a new version exists it notifies you and offers "Update and Restart" (one click).
    func startUpdateChecks() {
        let env = ProcessInfo.processInfo.environment
        if env["TJ_FEED_URL"] == nil { UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) { self.checkForUpdate(manual: false) }
        updateTimer = Timer.scheduledTimer(withTimeInterval: 6 * 3600, repeats: true) { _ in self.checkForUpdate(manual: false) }
    }

    @objc func checkNow() { checkForUpdate(manual: true) }

    func newer(_ a: String, than b: String) -> Bool { a.compare(b, options: .numeric) == .orderedDescending }

    func info(_ title: String, _ text: String) {
        let a = NSAlert(); a.messageText = title; a.informativeText = text; a.runModal()
    }

    func checkForUpdate(manual: Bool) {
        if checking { return }
        checking = true
        let url = ProcessInfo.processInfo.environment["TJ_FEED_URL"].flatMap(URL.init(string:)) ?? feedURL
        var req = URLRequest(url: url, timeoutInterval: 20)
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        req.setValue("TradingJournalMac", forHTTPHeaderField: "User-Agent")
        URLSession.shared.dataTask(with: req) { data, _, _ in
            DispatchQueue.main.async {
                self.checking = false
                guard let data = data, let list = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] else {
                    if manual { self.info("Couldn't check for updates", "Check your internet connection and try again.") }
                    return
                }
                var best: (String, URL)?
                for r in list {
                    guard let tag = r["tag_name"] as? String, tag.hasPrefix("mac-v"),
                          (r["draft"] as? Bool) != true, (r["prerelease"] as? Bool) != true,
                          let assets = r["assets"] as? [[String: Any]],
                          let a = assets.first(where: { ($0["name"] as? String) == "TradingJournal-mac.zip" }),
                          let s = a["browser_download_url"] as? String, let u = URL(string: s) else { continue }
                    let v = String(tag.dropFirst(5))
                    if best == nil || self.newer(v, than: best!.0) { best = (v, u) }
                }
                let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
                if let b = best, self.newer(b.0, than: current) {
                    self.pending = (b.0, b.1)
                    self.announce()
                } else if manual {
                    self.info("You're up to date", "Trading Journal \(current) is the latest version.")
                }
            }
        }.resume()
    }

    func announce() {
        guard let p = pending else { return }
        if NSApp.isActive || ProcessInfo.processInfo.environment["TJ_AUTO_YES"] != nil { promptUpdate(); return }
        let c = UNMutableNotificationContent()
        c.title = "Trading Journal update"
        c.body = "Version \(p.version) is ready. Open the app to update and restart."
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "tj-update", content: c, trigger: nil))
        promptWhenActive = true
    }

    func applicationDidBecomeActive(_ note: Notification) {
        if promptWhenActive { promptWhenActive = false; promptUpdate() }
    }

    func promptUpdate() {
        guard let p = pending, !prompting else { return }
        prompting = true
        let a = NSAlert()
        a.messageText = "A new version is available"
        a.informativeText = "Trading Journal \(p.version) is ready. Click Update to download it and restart the app. Your journal and sign-in stay as they are."
        a.addButton(withTitle: "Update and Restart")
        a.addButton(withTitle: "Later")
        let auto = ProcessInfo.processInfo.environment["TJ_AUTO_YES"] != nil // for testing only
        let r: NSApplication.ModalResponse = auto ? .alertFirstButtonReturn : a.runModal()
        prompting = false
        if r == .alertFirstButtonReturn { install(p.zip) }
    }

    // Downloads the new app, then swaps it in after this one quits and opens it again.
    func install(_ zip: URL) {
        let dest = Bundle.main.bundleURL
        let overridden = ProcessInfo.processInfo.environment["TJ_FEED_URL"] != nil
        let hostOK = overridden || ["github.com", "githubusercontent.com"].contains { (zip.host ?? "").hasSuffix($0) }
        guard hostOK else { return }
        guard FileManager.default.isWritableFile(atPath: dest.deletingLastPathComponent().path), !dest.path.contains("/AppTranslocation/") else {
            NSWorkspace.shared.open(releasesPage)
            info("Move the app into Applications first", "The app can only update itself from the Applications folder. The download page is open in your browser.")
            return
        }
        URLSession.shared.downloadTask(with: zip) { tmp, _, err in
            // The temporary file is deleted when this handler returns, so keep it right away.
            let kept = tmp.flatMap { t -> URL? in
                let k = FileManager.default.temporaryDirectory.appendingPathComponent("tj-\(UUID().uuidString).zip")
                return (try? FileManager.default.moveItem(at: t, to: k)) != nil ? k : nil
            }
            DispatchQueue.main.async {
                guard let zipFile = kept, err == nil else { self.info("The update didn't finish", "Couldn't download it. Try again later."); return }
                let fm = FileManager.default
                let work = fm.temporaryDirectory.appendingPathComponent("tj-update-\(UUID().uuidString)")
                do {
                    try fm.createDirectory(at: work, withIntermediateDirectories: true)
                    let unzip = Process()
                    unzip.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
                    unzip.arguments = ["-x", "-k", zipFile.path, work.path]
                    try unzip.run(); unzip.waitUntilExit()
                    try? fm.removeItem(at: zipFile)
                    guard unzip.terminationStatus == 0,
                          let app = try fm.contentsOfDirectory(atPath: work.path).first(where: { $0.hasSuffix(".app") }),
                          fm.fileExists(atPath: work.appendingPathComponent(app + "/Contents/MacOS").path) else { throw NSError(domain: "tj", code: 1) }
                    let sh = Process()
                    sh.executableURL = URL(fileURLWithPath: "/bin/sh")
                    sh.arguments = ["-c", "while kill -0 \(getpid()) 2>/dev/null; do sleep 0.2; done; rm -rf \"$1\" && mv \"$2\" \"$1\" && open \"$1\"; rm -rf \"$3\"",
                                    "sh", dest.path, work.appendingPathComponent(app).path, work.path]
                    sh.standardOutput = FileHandle.nullDevice
                    sh.standardError = FileHandle.nullDevice
                    try sh.run()
                    NSApp.terminate(nil)
                } catch {
                    self.info("The update didn't finish", "The download couldn't be installed. You can download it from the releases page instead.")
                    NSWorkspace.shared.open(releasesPage)
                }
            }
        }.resume()
    }

    // The browser finished signing in and came back as tradetracker://auth?...#...: hand the result to the page.
    func application(_ app: NSApplication, open urls: [URL]) {
        guard let url = urls.first(where: { $0.scheme == "tradetracker" }) else { return }
        handleCallback(url)
    }
    func handleCallback(_ url: URL) {
        let parts = URLComponents(url: url, resolvingAgainstBaseURL: false)
        var site = URLComponents(url: siteURL, resolvingAgainstBaseURL: false)!
        site.query = parts?.query ?? "app=1" // a changed address makes the page reload and read the sign-in
        site.fragment = parts?.fragment
        if let u = site.url { web.load(URLRequest(url: u)) }
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ app: NSApplication) -> Bool { true }
    func applicationShouldHandleReopen(_ app: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { window.makeKeyAndOrderFront(nil) }
        return true
    }

    // MARK: menu
    func buildMenu() {
        let main = NSMenu()
        func item(_ title: String, _ sel: Selector?, _ key: String = "", _ mods: NSEvent.ModifierFlags = .command, target: AnyObject? = nil) -> NSMenuItem {
            let i = NSMenuItem(title: title, action: sel, keyEquivalent: key)
            i.keyEquivalentModifierMask = mods
            i.target = target
            return i
        }
        func add(_ title: String, _ items: [NSMenuItem]) {
            let top = NSMenuItem(); main.addItem(top)
            let m = NSMenu(title: title); items.forEach { m.addItem($0) }; top.submenu = m
        }
        add("Trading Journal", [
            item("About Trading Journal", #selector(NSApplication.orderFrontStandardAboutPanel(_:))),
            item("Check for Updates…", #selector(checkNow), target: self),
            .separator(),
            item("Hide Trading Journal", #selector(NSApplication.hide(_:)), "h"),
            item("Hide Others", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option]),
            .separator(),
            item("Quit Trading Journal", #selector(NSApplication.terminate(_:)), "q"),
        ])
        add("Edit", [
            item("Undo", Selector(("undo:")), "z"),
            item("Redo", Selector(("redo:")), "z", [.command, .shift]),
            .separator(),
            item("Cut", #selector(NSText.cut(_:)), "x"),
            item("Copy", #selector(NSText.copy(_:)), "c"),
            item("Paste", #selector(NSText.paste(_:)), "v"),
            item("Select All", #selector(NSText.selectAll(_:)), "a"),
        ])
        add("View", [
            item("Reload", #selector(reload), "r", target: self),
            item("Back", #selector(goBack), "[", target: self),
            item("Forward", #selector(goForward), "]", target: self),
            .separator(),
            item("Actual Size", #selector(zoomReset), "0", target: self),
            item("Zoom In", #selector(zoomIn), "=", target: self),
            item("Zoom Out", #selector(zoomOut), "-", target: self),
            .separator(),
            item("Enter Full Screen", #selector(NSWindow.toggleFullScreen(_:)), "f", [.command, .control]),
        ])
        add("Window", [
            item("Minimize", #selector(NSWindow.performMiniaturize(_:)), "m"),
            item("Close", #selector(NSWindow.performClose(_:)), "w"),
        ])
        NSApp.mainMenu = main
    }

    @objc func reload() { web.reload() }
    @objc func goBack() { web.goBack() }
    @objc func goForward() { web.goForward() }
    @objc func zoomReset() { web.pageZoom = 1 }
    @objc func zoomIn() { web.pageZoom = min(3, web.pageZoom + 0.1) }
    @objc func zoomOut() { web.pageZoom = max(0.5, web.pageZoom - 0.1) }

    // MARK: navigation
    func isInside(_ url: URL?) -> Bool {
        guard let host = url?.host?.lowercased() else { return true } // about:, blob:, data: stay inside
        return insideHosts.contains { host == $0 || host.hasSuffix("." + $0) }
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if action.shouldPerformDownload { return decisionHandler(.download) }
        // Only whole-page navigations can be sent to the browser; frames inside a page (Google's sign-in checks) load normally.
        let isPage = action.targetFrame?.isMainFrame ?? true
        // Google refuses to sign in inside an app window. Do that step in your normal browser instead; the
        // browser sends you back to this app through tradetracker://auth (see handleCallback).
        if isPage, let url = action.request.url, let host = url.host, host.hasSuffix("supabase.co"), url.path == "/auth/v1/authorize",
           var c = URLComponents(url: url, resolvingAgainstBaseURL: false) {
            var items = (c.queryItems ?? []).filter { $0.name != "redirect_to" }
            items.append(URLQueryItem(name: "redirect_to", value: "tradetracker://auth"))
            c.queryItems = items
            if let out = c.url { NSWorkspace.shared.open(out) }
            return decisionHandler(.cancel)
        }
        if isPage, let url = action.request.url, ["http", "https"].contains(url.scheme ?? ""), !isInside(url) {
            NSWorkspace.shared.open(url) // other websites open in your browser
            return decisionHandler(.cancel)
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        decisionHandler(response.canShowMIMEType ? .allow : .download)
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) { download.delegate = self }
    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) { download.delegate = self }

    // Links that ask for a new window: open the page here if it is ours, else in the browser.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = action.request.url {
            if isInside(url) { webView.load(action.request) } else { NSWorkspace.shared.open(url) }
        }
        return nil
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { showOffline(error) }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { showOffline(error) }
    func showOffline(_ error: Error) {
        if (error as NSError).code == NSURLErrorCancelled { return }
        let html = """
        <meta name=viewport content="width=device-width,initial-scale=1"><body style="margin:0;height:100vh;display:grid;place-items:center;background:#0d0d10;color:#eee;font:16px -apple-system,sans-serif;text-align:center">
        <div><h2 style="margin:0 0 8px">Can't reach Trading Journal</h2><p style="color:#9a9aa5;margin:0 0 18px">Check your internet connection.</p>
        <a href="\(siteURL.absoluteString)" style="display:inline-block;padding:10px 20px;border-radius:99px;background:#fff;color:#111;text-decoration:none;font-weight:600">Try again</a></div></body>
        """
        web.loadHTMLString(html, baseURL: siteURL)
    }

    // MARK: downloads (the Export button saves a .zip)
    func download(_ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
        let dir = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first!
        var dest = dir.appendingPathComponent(suggestedFilename)
        var n = 1
        let base = dest.deletingPathExtension().lastPathComponent, ext = dest.pathExtension
        while FileManager.default.fileExists(atPath: dest.path) {
            dest = dir.appendingPathComponent("\(base) (\(n))" + (ext.isEmpty ? "" : "." + ext)); n += 1
        }
        downloadTarget[ObjectIdentifier(download)] = dest
        completionHandler(dest)
    }
    func downloadDidFinish(_ download: WKDownload) {
        if let url = downloadTarget.removeValue(forKey: ObjectIdentifier(download)) {
            NSWorkspace.shared.activateFileViewerSelecting([url])
        }
    }
    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        downloadTarget.removeValue(forKey: ObjectIdentifier(download))
        let a = NSAlert(); a.messageText = "The download didn't finish"; a.informativeText = error.localizedDescription; a.runModal()
    }

    // MARK: file pickers, alerts, microphone
    func webView(_ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping ([URL]?) -> Void) {
        let p = NSOpenPanel()
        p.allowsMultipleSelection = parameters.allowsMultipleSelection
        p.canChooseDirectories = parameters.allowsDirectories
        p.begin { completionHandler($0 == .OK ? p.urls : nil) }
    }
    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let a = NSAlert(); a.messageText = message; a.runModal(); completionHandler()
    }
    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let a = NSAlert(); a.messageText = message; a.addButton(withTitle: "OK"); a.addButton(withTitle: "Cancel")
        completionHandler(a.runModal() == .alertFirstButtonReturn)
    }
    func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin, initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType, decisionHandler: @escaping (WKPermissionDecision) -> Void) {
        decisionHandler(origin.host == "codebymohsin.github.io" ? .grant : .deny) // voice notes
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
