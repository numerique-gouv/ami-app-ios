//
//  ServiceViewModel.swift
//  AMI-Production
//
//  Created by Nicolas Buquet on 13/02/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation
import UIKit
import WebKit

@MainActor
@Observable
class ServiceViewModel: NSObject {
    typealias BackToAmiViewAction = () -> Void

    private let webViewViewModel: SwiftUIWebView.ViewModel
    /// The presenter of the permission dialogs (e.g. leaving the trust zone).
    /// Installed by `ServiceView` via `requestPermissionDialog(presenter:)`
    private let _requestPermissionPresenter = RequestPermissionPresenter()
    private let analyticsTracker: any AnalyticsTracker
    /// The action to call when the `back` button is tapped.
    var backToAmiViewAction: BackToAmiViewAction?

    var webViewModel: SwiftUIWebView.ViewModel {
        webViewViewModel
    }

    var requestPermissionPresenter: RequestPermissionPresenter {
        _requestPermissionPresenter
    }

    init(rootUrl: URL,
         websiteDataStore: WKWebsiteDataStore,
         refererUrl: URL? = nil,
         specialLinkHandler: any SpecialLinkProtocol,
         trustZoneGate: any TrustZoneGate,
         analyticsTracker: any AnalyticsTracker,
         backToAmiViewAction: BackToAmiViewAction?) {
        // Assign first to local variable to be able to use it to instantiate `settingsViewViewModel` without referencing `self`.
        let navigationHandler = ServiceViewNavigationHandler(rootUrl: rootUrl,
                                                             specialLinkHandler: specialLinkHandler,
                                                             trustZoneGate: trustZoneGate)
        let defaultNavigationState = DefaultWebViewNavigationState()

        let userScripts = ServiceViewUserScripts()
        let webViewViewModel = SwiftUIWebView.ViewModel(rootUrl: rootUrl,
                                                        websiteDataStore: websiteDataStore,
                                                        navigationHandler: navigationHandler,
                                                        navigationState: defaultNavigationState,
                                                        refererUrl: refererUrl,
                                                        initialUserScripts: userScripts)
        self.webViewViewModel = webViewViewModel
        self.analyticsTracker = analyticsTracker
        self.backToAmiViewAction = backToAmiViewAction

        super.init()

        // Now that `self` is initialized, inject ServiceViewModel into ServiceViewNavigationHandler.
        navigationHandler.viewModel = self

        AppLog.viewModel.debug("\(AppLog.logHeader(self)) Init Service view model for url: \(rootUrl)")
    }

    deinit {
        AppLog.viewModel.debug("\(AppLog.logHeader(self)) deinit")
    }

    /// Asks the user, via the permission dialog, whether to open an
    /// untrusted destination (linked from the Service) in the external browser.
    func authorizeLeavingTrustZone() async -> RequestedPermissionState {
        let userPermission = await requestPermissionPresenter.requestPermission(icon: Asset.Images.exitTrustZoneIcon.swiftUIImage,
                                                                                title: AMIL10n.exitTrustZoneDialogTitle,
                                                                                message: AMIL10n.exitTrustZoneDialogMessage,
                                                                                allowButtonLabel: AMIL10n.commonContinue,
                                                                                declineButtonLabel: AMIL10n.commonCancel)

        // For now, we already opened a Service view to navigate to external Service.
        // Close the Service view becasue whatever the user answer (.authorize / .denied)
        // This Service view is just a relay and will stay empty.
        backToAmiViewAction?()

        return userPermission
    }

    // MARK: - Analytics

    func trackAnalyticsScreenAccess() {
        analyticsTracker.track(.serviceScreenAppeared)
    }

    func trackAnalyticsUntrustedServiceAccess() {
        analyticsTracker.track(.untrustedServiceLaunched)
    }
}
