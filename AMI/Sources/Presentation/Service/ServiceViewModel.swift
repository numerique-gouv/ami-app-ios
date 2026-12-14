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

    private let untrackedProcedureFeature: UntrackedProcedureFeature
    // Untracked banner display state
    private var isUntrackedProcedure = false // Can toggle to `true` after check by `UntrackedProcedureFeature`.
    private var isUntrackedBannerClosedByUser = false

    let webViewViewModel: SwiftUIWebView.ViewModel
    var backToAmiViewAction: BackToAmiViewAction?

    init(rootUrl: URL,
         websiteDataStore: WKWebsiteDataStore,
         refererUrl: URL? = nil,
         specialLinkHandler: any SpecialLinkProtocol,
         untrackedProcedureFeature: UntrackedProcedureFeature,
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
        self.untrackedProcedureFeature = untrackedProcedureFeature
        self.backToAmiViewAction = backToAmiViewAction

        super.init()

        asyncCheckUntrackedProcedureStatus(for: rootUrl)

        AppLog.viewModel.debug("\(AppLog.logHeader(self)) Init Service view model for url: \(rootUrl)")
    }

    private func asyncCheckUntrackedProcedureStatus(for url: URL) {
        Task { [weak self] in
            guard let self else {
                return
            }

            do {
                let isUntracked = try await untrackedProcedureFeature.isUntracked(for: url)
                isUntrackedProcedure = isUntracked
            } catch {
                // Unable to check untracked procedure status.
                // Return without touching default status (`false`).
                // No banner will be displayed.
                AppLog.viewModel.error("\(AppLog.logHeader(self)) Untracked check failed for \(url): \(error)")
            }
        }
    }

    /// Whether the untracked-procedure banner must be displayed: the
    /// check reported the URL as untracked and the user has not
    /// dismissed the banner.
    var isUntrackedBannerVisible: Bool {
        isUntrackedProcedure && !isUntrackedBannerClosedByUser
    }

    /// Dismisses the banner for the rest of this view model's lifetime.
    func closeUntrackedBanner() {
        isUntrackedBannerClosedByUser = true
    }

    deinit {
        AppLog.viewModel.debug("\(AppLog.logHeader(self)) deinit")
    }
}
