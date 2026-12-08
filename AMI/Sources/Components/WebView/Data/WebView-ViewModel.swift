//
//  WebView-ViewModel.swift
//  AMI-Production
//
//  Created by Nicolas Buquet on 13/02/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation
import WebKit

extension SwiftUIWebView {
    @MainActor
    @Observable
    class ViewModel: NSObject {
        weak var webView: WKWebView? {
            didSet {
                configureWebView()
            }
        }

        let rootUrl: URL
        let configuration = WKWebViewConfiguration()
        let navigationHandler: any WebViewNavigationHandler
        let navigationState: any WebViewNavigationState
        let refererUrl: URL?
        private let userScripts: WebViewUserScripts?
        let allowsBackForwardNavigationGestures: Bool
        #if DEBUG
            // Property `acceptSelfSignedCertificate` that can be set to TRUE
            // when debugging against a local backend server using a self-signed certificate.
            var acceptSelfSignedCertificate = false
        #endif
        /// Protocol used to decide how to handle web links to new window ("target=_blank")
        /// By default, links open in current webview.
        weak var navigateToNewWindowManager: WebViewNavigateToNewWindow?

        private(set) var isLoading = false
        private(set) var estimatedProgress = CGFloat(0.0)

        private var loadingStateObserver: NSKeyValueObservation?
        private var loadingProgressObserver: NSKeyValueObservation?

        var localStorageManager: WebViewLocalStorageManager?

        // Alert to display above webView.
        var alertModel: AlertModel?

        // Web Downloader properties
        private let downloader = WebViewDownloadCoordinator()
        var showFileToSaveUI = false
        var fileToSaveSourceURL: URL?

        init(rootUrl: URL,
             websiteDataStore: WKWebsiteDataStore,
             navigationHandler: any WebViewNavigationHandler,
             navigationState: any WebViewNavigationState,
             refererUrl: URL? = nil,
             initialUserScripts: WebViewUserScripts? = nil,
             allowsBackForwardNavigationGestures: Bool = true) {
            self.rootUrl = rootUrl
            configuration.websiteDataStore = websiteDataStore
            self.navigationHandler = navigationHandler
            self.navigationState = navigationState
            self.refererUrl = refererUrl

            userScripts = initialUserScripts
            self.allowsBackForwardNavigationGestures = allowsBackForwardNavigationGestures

            super.init()

            // Initialize Downloader start and completion handlers,
            downloader.onDownloadStarted = downloadDidStart(_:)
            downloader.onDownloadComplete = downloadDidFinish(_:)

            addUserScripts(userScripts: initialUserScripts)

            configureWebView()

            AppLog.viewModel.info("\(AppLog.logHeader(self)) Don't forget to call `loadInitialPage()` in your subclass to load your webView content when your ViewModel is fully ready.")
        }

        // Set `addUserScripts` method public because it can be used later than at `init` call if a script needs async values.
        func addUserScripts(userScripts: WebViewUserScripts?) {
            guard let scripts = userScripts?.scripts else {
                return
            }

            Task { @MainActor in
                for userScript in scripts {
                    configuration.userContentController.addUserScript(userScript.script)
                    // Use WeakScriptMessageHandler to avoid retain cycle:
                    //   WebView.ViewModel -> WKWebViewConfiguration -> WKUserContentController -> WebView.ViewModel (self)
                    configuration.userContentController.add(WeakScriptMessageHandler(self), name: userScript.name)
                }
            }
        }

        private nonisolated func removeAllUserScripts() {
            // WKUserContentController holds a strong reference to every registered
            // WKScriptMessageHandler, which would create a retain cycle because
            // `configuration` is also strongly held by this view model.
            Task { @MainActor in
                configuration.userContentController.removeAllScriptMessageHandlers()
            }
        }

        // Called by the webView:
        //   - mandatory to be called by the webView because of the parameter
        //   - it is the webView who knows what to do with the changes.
        private func configureWebView() {
            guard let webView else {
                loadingStateObserver = nil
                loadingProgressObserver = nil
                localStorageManager = nil
                return
            }
            webView.navigationDelegate = self
            webView.uiDelegate = self

            loadingStateObserver = webView.observe(\.isLoading) { webView, _ in
                Task { @MainActor [weak self] in
                    self?.isLoading = webView.isLoading
                }
            }

            loadingProgressObserver = webView.observe(\.estimatedProgress) { webView, _ in
                Task { @MainActor [weak self] in
                    self?.estimatedProgress = webView.estimatedProgress
                }
            }

            localStorageManager = WebViewLocalStorageManager(webView: webView)
        }

        deinit {
            // Remove all user scripts to be sure to not keep a reference
            // to a message handler that could cause a retain cycle.
            removeAllUserScripts()
        }

        var canGoBack: Bool {
            webView?.canGoBack ?? false
        }

        func goBack() {
            webView?.goBack()
        }

        @MainActor
        private func loadUrl(url: URL) {
            var request = URLRequest(url: url)
            if let refererUrl {
                request.setValue(refererUrl.absoluteString, forHTTPHeaderField: "Referer")
            }
            webView?.load(request)
        }

        @MainActor
        func loadInitialPage() {
            loadUrl(url: rootUrl)
        }

        /// Opens the destination URL in the external browser.
        ///
        /// Used for navigations that are cancelled in the web view but whose
        /// user has authorized leaving the trust zone.
        func loadInExternalBrowser(url: URL) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }

        @MainActor
        func goBackToLastVisitedPage() {
            guard let targetUrl = URL(string: "/#/back", relativeTo: rootUrl) else {
                AppLog.viewModel.warning("\(AppLog.logHeader(self)) Error: unable to build last visited page url.")
                return
            }
            loadUrl(url: targetUrl)
        }

        // The `goBackToRootUrl()` method doesn't seem to work reliably with Single Page Application in WKWebView.
        // The web page seems to be blocked on a blank page during loading.
        @MainActor
        func goBackToRootUrl() {
            guard let webView,
                  let firstItem = webView.backForwardList.backList.first,
                  firstItem.initialURL == rootUrl else {
                return
            }
            webView.go(to: firstItem)
        }

        // Downloader started handler
        private func downloadDidStart(_ result: Result<String, Error>) {
            // TODO: Display information to user about Download starting.
            AppLog.viewModel.info("\(AppLog.logHeader(self)) downloadDidStart: \(String(describing: result))")
        }

        // Downloader completion handler
        private func downloadDidFinish(_ result: Result<URL, Error>) {
            AppLog.viewModel.info("\(AppLog.logHeader(self)) DownloadDidFinish: \(String(describing: result))")
            switch result {
            case let .success(downloadUrl):
                fileToSaveSourceURL = downloadUrl
                showFileToSaveUI = true
            case let .failure(error):
                AppLog.viewModel.error("\(AppLog.logHeader(self)) DownloadDidFinish with error: \(String(describing: error))")
            }
        }

        // FileMover completion handlers
        func moveFileDidComplete(sourceUrl: URL?, result: Result<URL, any Error>) {
            AppLog.viewModel.info("\(AppLog.logHeader(self)) MoveFileDidComplete: \(String(describing: result))")
            fileToSaveSourceURL = nil
            if let sourceUrl {
                downloader.cleanup(downloadedUrl: sourceUrl)
            }
        }

        func moveFileCanceled(sourceUrl: URL?) {
            AppLog.viewModel.info("\(AppLog.logHeader(self)) MoveFileCanceled")
            if let sourceUrl {
                downloader.cleanup(downloadedUrl: sourceUrl)
            }
        }
    }
}

extension SwiftUIWebView.ViewModel: WKScriptMessageHandler {
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        // Dispatch message to message handler, passing the view model to be able to act on it.
        AppLog.viewModel.notice("\(AppLog.logHeader(self)) didReceive message: \(message.name)")
        userScripts?.userScriptEmittedMessage(message, for: self)
    }
}

// MARK: - WKNavigationDelegate

extension SwiftUIWebView.ViewModel: @MainActor WKNavigationDelegate {
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        loadInitialPage()
    }

    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction,
                 preferences: WKWebpagePreferences) async -> (WKNavigationActionPolicy, WKWebpagePreferences) {
        // Analyse the navigation type for the destination URL.
        let navigationType = await navigationHandler.navigationType(for: navigationAction)

        // Check the navigation policy for this navigation type.
        let navigationPolicy = await navigationHandler.policy(for: navigationType)

        // Handle navigation based on navigation type and policy.
        await handleNavigation(navigationAction: navigationAction,
                               navigationType: navigationType,
                               navigationPolicy: navigationPolicy)

        // Convert Domain navigation policy to WebKit navigation policy.
        switch navigationPolicy {
        case .allow: return (.allow, preferences)
        case .cancel: return (.cancel, preferences)
        case .download: return (.download, preferences)
        }
    }

    /// Performs the host-side side effects for a navigation being decided.
    ///
    /// Called by `decidePolicyFor` with the navigation type and policy that
    /// `navigationHandler` has already decided, and executes the action that
    /// accompanies each (type, policy) pair:
    /// - `.allow`: prepares the navigation and tells `navigationState` it is
    ///   about to start;
    /// - `.cancel` types that need preparation (promoted URL, external
    ///   trusted/untrusted domains): asks `navigationHandler` to run its
    ///   alternative action — e.g. open the destination as a Service, or in
    ///   the external browser once the user has authorized leaving the trust
    ///   zone;
    /// - `.specialLink`: tries to activate the link through the system; on
    ///   failure, displays an error alert.
    ///
    /// Never influences the policy returned to WebKit: the caller converts
    /// `navigationPolicy` to the WebKit policy independently, so a navigation
    /// can be cancelled here *and* still be opened elsewhere by the host.
    /// Cancelled types **needing preparation** must be listed explicitly in
    /// the switch — the catch-all `(_, .cancel)` case does nothing on purpose.
    private func handleNavigation(navigationAction: WKNavigationAction,
                                  navigationType: WebViewNavigationType,
                                  navigationPolicy: WebViewNavigationPolicy) async {
        switch (navigationType, navigationPolicy) {
        case (_, .allow):
            // Prepare navigation if navigation is allowed.
            navigationHandler.prepareNavigation(to: navigationType)
            navigationState.navigationWillStart(navigationAction: navigationAction)
        case (.promotedUrl, .cancel):
            // Prepare navigation for promoted URL.
            navigationHandler.prepareNavigation(to: navigationType)
        case let (.specialLink(specialLink), _):
            do {
                // Navigation type is `specialLink`. Try to activate the link via the system.
                try await navigationHandler.specialLinkHandler.handleLink(link: specialLink)
            } catch {
                alertModel = error.alert
            }
        case (.externalTrustedDomain, .cancel):
            // Navigation to external trusted domain is forbidden in Home webview.
            // Call `prepareNavigation()` to initiate the navigation in a separate webview.
            navigationHandler.prepareNavigation(to: navigationType)
        case (.externalUntrustedDomain, .cancel):
            // The navigation is canceled because it would navigate outside trust zone.
            // Ask for permission to continue navigation.
            if await navigationHandler.authorizeLeavingTrustZone() == .authorized {
                // Call `prepareNavigation()` to initiate the navigation in external browser.
                navigationHandler.prepareNavigation(to: navigationType)
            }
        case (_, .cancel):
            // Other cancelled types **needing preparation** must be listed here.
            break
        default:
            break
        }
    }

    func webView(_ webView: WKWebView,
                 respondTo challenge: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?) {
        #if DEBUG
            if acceptSelfSignedCertificate,
               challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
               let serverTrust = challenge.protectionSpace.serverTrust {
                let credential = URLCredential(trust: serverTrust)
                return (.useCredential, credential)
            }
        #endif

        return (.performDefaultHandling, nil)
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        navigationState.navigationDidStart()
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        navigationState.navigationDidFailed(withError: error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) {
        navigationState.navigationDidFailed(withError: error)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        navigationState.navigationDidFinish()
    }

    // Response the web view can't render itself (.zip, .xlsx, Content-Disposition: attachment…)
    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationResponse: WKNavigationResponse) async -> WKNavigationResponsePolicy {
        if navigationResponse.canShowMIMEType {
            .allow
        } else {
            .download
        }
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        download.delegate = downloader
    }

    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        download.delegate = downloader
    }
}

extension SwiftUIWebView.ViewModel: WKUIDelegate {
    /// Delegate method called when an activated link has attribute "target=_blank".
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard let navigateToNewWindowManager else {
            webView.load(navigationAction.request)
            return nil
        }

        guard let destinationUrl = navigationAction.request.url else {
            return nil
        }

        switch navigateToNewWindowManager.destinationForNewWindow(sourceWebView: webView,
                                                                  configuration: configuration,
                                                                  navigationAction: navigationAction,
                                                                  windowFeatures: windowFeatures) {
        case .currentWebView:
            webView.load(URLRequest(url: destinationUrl))
        case .newWebView:
            navigateToNewWindowManager.loadInNewWebView(url: destinationUrl)
        case .externalBrowser:
            loadInExternalBrowser(url: destinationUrl)
        }

        // Always return nil. The destination is already handled by one of the switch case.
        return nil
    }
}
