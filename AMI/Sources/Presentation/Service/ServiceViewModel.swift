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

    // Untracked banner display state
    private let isUntrackedProcedure: Bool
    private var isUntrackedBannerClosedByUser = false

    let webViewViewModel: SwiftUIWebView.ViewModel
    var backToAmiViewAction: BackToAmiViewAction?

    init(rootUrl: URL,
         websiteDataStore: WKWebsiteDataStore,
         refererUrl: URL? = nil,
         specialLinkHandler: any SpecialLinkProtocol,
         isUntrackedProcedure: Bool?,
         backToAmiViewAction: BackToAmiViewAction?) {
        // Assign first to local variable to be able to use it to instantiate `settingsViewViewModel` without referencing `self`.
        let navigationHandler = ServiceViewNavigationHandler(rootUrl: rootUrl,
                                                             specialLinkHandler: specialLinkHandler)
        let defaultNavigationState = DefaultWebViewNavigationState()

        let userScripts = ServiceViewUserScripts()
        let webViewViewModel = SwiftUIWebView.ViewModel(rootUrl: rootUrl,
                                                        websiteDataStore: websiteDataStore,
                                                        navigationHandler: navigationHandler,
                                                        navigationState: defaultNavigationState,
                                                        refererUrl: refererUrl,
                                                        initialUserScripts: userScripts)
        self.webViewViewModel = webViewViewModel
        // If untracked procedure state is undefined, consider the procedure can be tracked.
        self.isUntrackedProcedure = isUntrackedProcedure ?? false
        self.backToAmiViewAction = backToAmiViewAction

        super.init()

        AppLog.viewModel.debug("\(AppLog.logHeader(self)) Init Service view model for url: \(rootUrl)")
    }

    var isUntrackedBannerVisible: Bool {
        isUntrackedProcedure && !isUntrackedBannerClosedByUser
    }

    func closeUntrackedBanner() {
        isUntrackedBannerClosedByUser = true
    }

    deinit {
        AppLog.viewModel.debug("\(AppLog.logHeader(self)) deinit")
    }
}
