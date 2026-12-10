//
//  HomeViewModel.swift
//  AMI-Production
//
//  Created by Nicolas Buquet on 13/02/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Combine
import Foundation
import UIKit
import WebKit

@MainActor
@Observable
class HomeViewModel: NSObject {
    /// The name of the cookie containing the authentication token.
    private static let AUTHENTICATION_COOKIE_NAME = "token"
    /// Don't present Onboarding panel more than once a day.
    private static let MINIMUM_TIME_IMTERVAL_BETWEEN_ONBOARDING_NOTIFICATION = Double(24 * 60 * 60)

    // MARK: - Dependencies

    /// Dependencies received as parameters or built during initialisation.
    let notificationManager: NotificationManager
    let webViewViewModel: SwiftUIWebView.ViewModel
    /// The feature to handle navigation to URL destinations implemented as a native SwiftUI view.
    var promotedUrls: PromotedUrlsFeature?
    /// The handler to detect and activate special links.
    let specialLinkHandler: any SpecialLinkProtocol
    /// The gate that decides whether a destination URL belongs to a trusted zone.
    let trustZoneGate: any TrustZoneGate

    // MARK: - States

    /// Flags observed by View to update its state
    var showSettings = false
    var isPresentingOnboardingView = false
    var selectedDestination: ServiceLinkViewModel?
    /// The presenter of the permission dialogs (e.g. leaving the trust zone).
    /// Installed by `HomeView` via `requestPermissionDialog(presenter:)`.
    let requestPermissionPresenter = RequestPermissionPresenter()
    // Temporarily display back button when on OIDC page.
    var showBackButton = false

    private var lastOnboardingPresentationTime = Date.distantPast

    // MARK: - Init

    init(rootUrl: URL,
         websiteDataStore: WKWebsiteDataStore,
         specialLinkHandler: any SpecialLinkProtocol,
         trustZoneGate: any TrustZoneGate,
         notificationManager: NotificationManager) {
        let navigationHandler = HomeViewNavigationHandler(rootUrl: rootUrl,
                                                          specialLinkHandler: specialLinkHandler,
                                                          trustZoneGate: trustZoneGate)
        let userScripts = HomeUserScripts()
        let webViewViewModel = SwiftUIWebView.ViewModel(rootUrl: rootUrl,
                                                        websiteDataStore: websiteDataStore,
                                                        navigationHandler: navigationHandler,
                                                        navigationState: HomeViewNavigationState(baseUrl: rootUrl),
                                                        initialUserScripts: userScripts)
        self.webViewViewModel = webViewViewModel
        self.notificationManager = notificationManager
        self.specialLinkHandler = specialLinkHandler
        self.trustZoneGate = trustZoneGate

        super.init()

        // Now that `self` is initialized, inject HomeViewModel into HomeViewNavigationHandler.
        navigationHandler.viewModel = self

        userScripts.userLoggedInAction = { [weak self] in self?.userLoginActions() }
        userScripts.userLoggedOutAction = { [weak self] in self?.userLogoutActions() }
        userScripts.webappIsReadyAction = { [weak self] in self?.webappIsReadyAction() }

        // Install webSocket regenerate event script.
        webViewViewModel.addUserScripts(userScripts: HomeWebSocketScripts())

        // Set NotificationManager base URL to register the device to AMI backend to allow Push Notifications.
        setNotificationManagerBaseUrl(rootUrl)

        Task { @MainActor in
            // `HomeNativeInfosScripts` needs to await for deviceID value.
            // It can't be called directly from `init`.
            let nativeInfosScript = await HomeNativeInfosScripts()
            webViewViewModel.addUserScripts(userScripts: nativeInfosScript)

            // Load initial page now that viewModel is fully ready.
            loadInitialPage()
        }
    }

    @MainActor
    private func loadInitialPage() {
        // Pass attached webView to `navigationState` to handle web page archiving.
        (webViewViewModel.navigationState as? HomeViewNavigationState)?.webView = webViewViewModel.webView
        webViewViewModel.loadInitialPage()
    }

    /// PromotedUrls Feature
    ///
    /// Aliased URLs loader
    ///
    @MainActor // `evaluateJavaScript` must be used from main thread only.
    @Sendable
    func loadUrlAliasedUrls() async throws(AliasedUrlsError) -> [AliasedUrlDTO] {
        guard let webView = webViewViewModel.webView else {
            AppLog.viewModel.notice("\(AppLog.logHeader(self)) webAppReadyPostActions not called because no webView initialzed")
            throw .pageNotReady
        }

        // Prepare javaScript script.
        let script = "window.WebAppBridge.getUrlAliases();"

        do {
            // Execute javaScript script
            guard let urlAliasesString = try await webView.evaluateJavaScript(script) as? String,
                  let urlAliasesData = urlAliasesString.data(using: .utf8) else {
                throw AliasedUrlsError.invalidPayload
            }

            let urlAliasesDto = try JSONDecoder().decode([AliasedUrlDTO].self, from: urlAliasesData)
            AppLog.viewModel.notice("\(AppLog.logHeader(self)) webAppReadyPostActions success")
            return urlAliasesDto
        } catch {
            AppLog.viewModel.notice("\(AppLog.logHeader(self)) webAppReadyPostActions failed to execute: \(error)")
            throw .invalidPayload
        }
    }

    // MARK: - Actions triggered by webview JS events.

    private func userLoginActions() {
        // Check if user made a choice about allowing Push notifications reception.
        Task {
            guard let userAuthenticationToken = await getUserAuthenticationToken else {
                // Unable to get user authentication token. Exit.
                AppLog.viewModel.notice("\(AppLog.logHeader(self)) Unable to get User Authentication token")
                return
            }

            // Set NotificationManager `userAuthenticationToken` now we have it
            // because a token renew can happen anytime if user already allowed notifications.
            setNotificationManagerUserAuthentificationToken(userAuthenticationToken)

            // Now that user is logged and we have its authentication token, we can proceed to
            // check its notification status and register to backend if needed.
            await checkNotificationStatus()
        }
    }

    private func userLogoutActions() {
        // Reset NotificationManager `userAuthenticationToken`.
        resetNotificationManagerUserAuthentificationToken()

        // Reset Notification status check when on logout to recheck it on next login.
        resetLastOnboardingPresentationTime()

        Task { @MainActor in
            // Remove all session data to avoid reusing automatically them on next connection.
            await webViewViewModel.localStorageManager?.deleteSessionLocalData()
            webViewViewModel.goBackToRootUrl()
        }
    }

    private func webappIsReadyAction() {
        Task {
            // PromotedUrls Feature
            //
            // Initialise `promotedUrls` only now to avoid the use of it in early navigation.
            // Early use would try to load the URL aliases although the script in the page
            // is not ready.
            let promotedUrls = PromotedUrlsFeature(catalogProvider: WeakCatalogProvider(self).load)

            // Prepare the PromotedUrls Feature viewModel when the web app is ready.
            // This will load the aliased URLs catalog using `loadUrlAliasedUrls` method.
            await promotedUrls.viewModel.prepare()

            // Now that `promotedUrls` is initialized, inject it into HomeViewNavigationHandler.
            (webViewViewModel.navigationHandler as? HomeViewNavigationHandler)?.promotedUrls = promotedUrls
        }
    }

    // MARK: - Onboarding (allow push notifications) panel presentation management

    /// Check if Push Notifications are allowed and present Onboarding panel if necessary.
    /// Called by `userLoginAction`.
    private func checkNotificationStatus() async {
        var shouldPresentOnboardingView = false

        switch await NotificationStatus.notificationsAuthorizationStatus() {
        case .notDetermined:
            // User logged event is called too often.
            // Only check Notifications Status once par session.
            shouldPresentOnboardingView = lastOnboardingPresentationTimeIsExpired()
        case .denied:
            // No need to present Onboarding view: user already made its choice.
            break
        case .authorized, .provisional, .ephemeral:
            // Always call `registerForRemoteNotifications` to refresh Apns token if necessary.
            // Apple recommends it ("Each time your app launches, it must register with APNs")
            //   https://developer.apple.com/library/archive/documentation/NetworkingInternet/Conceptual/RemoteNotificationsPG/HandlingRemoteNotifications.html
            await MainActor.run {
                UIApplication.shared.registerForRemoteNotifications()
            }
        @unknown default:
            AppLog.viewModel.warning("\(AppLog.logHeader(self)) Unknown Notification Authorization Status")
        }

        // Only check Notifications Status once par session.
        guard shouldPresentOnboardingView else {
            return
        }
        setLastOnboardingPresentationTimeToNow()

        Task { @MainActor in
            isPresentingOnboardingView = true
        }
    }

    private func lastOnboardingPresentationTimeIsExpired() -> Bool {
        Date.now.timeIntervalSince(lastOnboardingPresentationTime) > Self.MINIMUM_TIME_IMTERVAL_BETWEEN_ONBOARDING_NOTIFICATION
    }

    private func setLastOnboardingPresentationTimeToNow() {
        lastOnboardingPresentationTime = .now
    }

    private func resetLastOnboardingPresentationTime() {
        lastOnboardingPresentationTime = .distantPast
    }

    private func setNotificationManagerBaseUrl(_ url: URL) {
        notificationManager.setBaseUrl(url)
    }

    private func setNotificationManagerUserAuthentificationToken(_ token: String) {
        notificationManager.setUserAuthenticationToken(token)
    }

    private func resetNotificationManagerUserAuthentificationToken() {
        notificationManager.setUserAuthenticationToken(nil)
    }

    /// Called by the NotificationEventHandler implementation if Url matches `rootUrl`.
    func handleIncomingUrl(url: URL) {
        guard let notificationPageUrl = URL(string: "/#/notifications", relativeTo: url) else {
            return
        }

        Task { @MainActor in
            // Dismiss any Service view.
            backToAmiViewAction()
            // Go to Notifications screen.
            webViewViewModel.webView?.load(URLRequest(url: notificationPageUrl))
        }
    }

    // MARK: - WebSocket

    /// Emit javascript event `ami:regenerate-websocket` to inform webview websocket should be regenerated.
    func emitRegenerateWebSocketEvent() async {
        do {
            try await webViewViewModel.webView?.evaluateJavaScript(HomeWebSocketScripts.javascriptToEmitRegenerateEvent())
        } catch {
            AppLog.viewModel.notice("\(AppLog.logHeader(self)) Error sending javascript event `ami:regenerate-websocket`: \(error)")
        }
    }

    // MARK: - View models builders

    /// Builds the view model for the notifications settings panel.
    func makeSettingsViewModel() -> SettingsViewModel {
        SettingsViewModel(notificationManager: notificationManager, notificationsSettingDidChangeAction: { newValue in
            AppLog.viewModel.notice("\(AppLog.logHeader(self)) notificationsSettingDidChangeAction")
            Task { @MainActor in
                await self.webViewViewModel.localStorageManager?.writeInLocalStorage(key: "notifications_enabled", value: "\(newValue)")
            }
        })
    }

    /// Builds the view model for the onboarding panel.
    func makeOnboardingViewModel() -> OnboardingViewModel {
        let onboardingViewModel = OnboardingViewModel(notificationManager: notificationManager)
        onboardingViewModel.eventReceiver = { event in
            switch event {
            case .isDismissed:
                // Go back to root URL (to leave web page)
                Task { @MainActor in
                    self.webViewViewModel.goBackToRootUrl()
                    self.isPresentingOnboardingView = false
                }
            }
        }
        return onboardingViewModel
    }

    // MARK: - Helpers

    /// Get the auth token from cookie store.
    /// Return nil if no token is found.
    private var getUserAuthenticationToken: String? {
        get async {
            await webViewViewModel.configuration
                .websiteDataStore
                .httpCookieStore
                .allCookies()
                .first(where: { $0.name == Self.AUTHENTICATION_COOKIE_NAME })?.value.replacingOccurrences(of: "\"", with: "")
        }
    }

    /// Opens a trusted external destination in a dedicated Service view.
    ///
    /// Called by the navigation handler for `.externalTrustedDomain`: the
    /// navigation in the Home web view is cancelled and the destination is
    /// pushed as a Service instead.
    func setTrustedServiceDestination(destinationUrl: URL) {
        selectedDestination = ServiceLinkViewModel(destinationUrl: destinationUrl,
                                                   dataStore: webViewViewModel.configuration.websiteDataStore,
                                                   sourceUrl: webViewViewModel.webView?.url,
                                                   specialLinkHandler: specialLinkHandler,
                                                   trustZoneGate: trustZoneGate) { [weak self] in
            self?.backToAmiViewAction()
        }
    }

    /// Clears the pushed Service destination (if any).
    private func resetTrustedServiceDestination() {
        selectedDestination = nil
    }

    /// Asks the user, via the permission dialog, whether to open an
    /// untrusted destination in the external browser.
    func authorizeLeavingTrustZone() async -> RequestedPermissionState {
        await requestPermissionPresenter.requestPermission(icon: Asset.Images.exitTrustZoneIcon.swiftUIImage,
                                                           title: AMIL10n.exitTrustZoneDialogTitle,
                                                           message: AMIL10n.exitTrustZoneDialogMessage,
                                                           allowButtonLabel: AMIL10n.commonContinue,
                                                           declineButtonLabel: AMIL10n.commonCancel)
    }

    /// The action to execute when the user comes back to this view.
    /// Used by WebViewNavigationhandler as action to call when dismissing the pushed view.
    func backToAmiViewAction() {
        AppLog.viewModel.log("\(AppLog.logHeader(self)) call")
        resetTrustedServiceDestination()
        // Tell HomeView to go back to last visited page.
        webViewViewModel.goBackToLastVisitedPage()
    }
}

extension HomeViewModel: NotificationEventHandler {
    /// The action called by the Notification Publisher when a NotificationEvent is received.
    func handleReceivedNotificationEvent(event: NotificationEvent) async {
        // Only handle user tapped notification.
        guard case .userResponse = event.source else {
            return
        }

        // Call action only if the host of the application URL of the notification payload matches the base domain.
        if let targetApplicationUrl = try? event.decodePayload(as: NotificationEventPayload.self)?.applicationUrl,
           targetApplicationUrl.host() == webViewViewModel.rootUrl.host() {
            await handleIncomingUrl(url: targetApplicationUrl)
        } else {
            AppLog.viewModel.warning("\(AppLog.logHeader(self)) Unable to handle incoming notification event:\t\(event)")
        }
    }
}

// Define `WeakCatalogProvider` box to avoid a retain cycle
// (`load` would capture `self` strongly through the provider).
//
// NOTE: the provider must stay a *method reference*, not a closure
// literal. Swift currently drops the typed-throws clause when
// converting a closure literal to a typed function type, so
// `catalogProvider: { [weak self] in … }` fails to compile with
// "Invalid conversion of thrown error type 'any Error' to
// 'AliasedUrlsError'".
private final class WeakCatalogProvider: @unchecked Sendable {
    private weak var host: HomeViewModel?

    init(_ host: HomeViewModel) {
        self.host = host
    }

    @MainActor @Sendable
    func load() async throws(AliasedUrlsError) -> [AliasedUrlDTO] {
        guard let host else {
            throw .invalidPayload
        }
        return try await host.loadUrlAliasedUrls()
    }
}
