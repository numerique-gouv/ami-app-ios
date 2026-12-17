//
//  ServiceViewNavigationHandler.swift
//  AMI-xcodegen
//
//  Created by Nicolas Buquet on 21/10/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation
import WebKit

final class ServiceViewNavigationHandler: WebViewNavigationHandler {
    let rootUrl: URL
    /// The handler to detect and activate special links.
    let specialLinkHandler: any SpecialLinkProtocol
    /// The gate that decides whether a destination URL belongs to a trusted zone.
    let trustZoneGate: any TrustZoneGate
    /// The feature to handle navigation to URL destinations implemented as a native SwiftUI view.
    weak var promotedUrls: PromotedUrlsFeature?
    /// Weak reference to the view model, injected after `init` (the view
    /// model owns this handler; a strong reference would be a cycle).
    weak var viewModel: ServiceViewModel?

    init(rootUrl: URL,
         specialLinkHandler: any SpecialLinkProtocol,
         trustZoneGate: any TrustZoneGate) {
        self.rootUrl = rootUrl
        self.specialLinkHandler = specialLinkHandler
        self.trustZoneGate = trustZoneGate
    }

    /// Returns the navigation type decided from the navigation action.
    ///
    /// - Parameters: `navigationAction` the navigation action to analyze
    /// - Returns: the associated `WebViewNavigationType`
    func navigationType(for navigationAction: WKNavigationAction) async -> WebViewNavigationType {
        guard let targetUrl = navigationAction.request.url else {
            // No special restriction..
            return .sameWebview
        }

        // Check if link is explicitly marked as a download (e.g. <a download>) or is a downlodable destination for the application.
        if navigationAction.shouldPerformDownload || WebViewDownloadCoordinator.destinationUrlIsDownloadableFile(targetUrl) {
            return .downloadLink
        }

        // Check if it is a special link to intercept and dispatch to the operating system.
        if let specialLink = specialLinkHandler.specialLink(for: targetUrl) {
            return .specialLink(specialLink)
        }

        // If the destination url is outside the root domain, classify it
        // against the trust zone (.externalTrustedDomain / .externalUntrustedDomain).
        if !targetUrl.absoluteString.hasPrefix(rootUrl.absoluteString) {
            if await trustZoneGate.isTrusted(for: targetUrl) {
                return .externalTrustedDomain(targetUrl)
            } else {
                return .externalUntrustedDomain(targetUrl)
            }
        }

        return .sameWebview
    }

    /// The `WebViewNavigationPolicy` (.allow, .cancel, .download) associated to each navigation type for Service webview.
    func policy(for navigationType: WebViewNavigationType) async -> WebViewNavigationPolicy {
        switch navigationType {
        case .sameWebview: .allow
        case .promotedUrl: .cancel
        #if IS_AMI_PRODUCTION
            case .franceIdentiteApplication: .allow
        #endif
        case .oidcDomain: .allow
        case .aboutBlank: .allow
        case .externalTrustedDomain: .allow // Service webview is allowed to navigate to other domain.
        case .externalUntrustedDomain: .cancel // Block navigation to untrusted domain.
        case .downloadLink: .download
        case .specialLink: .cancel
        }
    }

    /// Called before starting the navigation to destination.
    func prepareNavigation(to destination: WebViewNavigationType) {
        switch destination {
        case let .promotedUrl(appRoute):
            AppLog.service.error("\(AppLog.logHeader(self)) Promoted URLs in ServiceView shouldn't occur. (AppRoute: \(appRoute)")
            fatalError("Promoted URLs in ServiceView shouldn't occur. (AppRoute: \(appRoute)")
        case let .externalUntrustedDomain(url):
            // Only reached when the user authorized leaving the trust zone.
            viewModel?.webViewModel.loadInExternalBrowser(url: url)
            viewModel?.trackAnalyticsUntrustedServiceAccess()
        default:
            // No special preparation needed for any destination.
            // Navigation to other domain URL is allowed in Service webview.
            break
        }
    }

    /// Forwards the permission request to the view model, which presents the
    /// dialog. Falls back to `.denied` if the view model is gone.
    func authorizeLeavingTrustZone() async -> RequestedPermissionState {
        guard let viewModel else {
            return .denied
        }
        return await viewModel.authorizeLeavingTrustZone()
    }
}
